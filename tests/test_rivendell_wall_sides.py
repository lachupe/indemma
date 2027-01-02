# reads: world
from __future__ import annotations

import gzip
import json
import math
import os
import sys
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

import place_by_hand as hand  # noqa: E402

from bake.coarse_plan import plan_world  # noqa: E402
from bake.edges import per_room, step  # noqa: E402
from bake.layout_py import overlay_check  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from bake.room_rules.room_facts.layout import Layout  # noqa: E402
from bake.room_rules.room_facts.overlay import Overlay  # noqa: E402
from bake.room_rules.room_facts.people import People  # noqa: E402
from bake.shared.grid import LEVEL_HEIGHT  # noqa: E402
from bake.side_pieces import side_frames, side_kits, side_portals  # noqa: E402
from tests import way_kinds  # noqa: E402

OVERLAYS = ROOT / "data" / "overlays"
SPECS = ROOT / "tools" / "place_by_hand"
NAME = "rivendell-wall-sides"
CELL = 16.0
SIDES = ("west", "north", "east", "south")
CITY = "space:rivendell-2"
ROOMS = [
    "8002", "8003", "8014", "8020", "8021", "8034", "8036", "8044", "8045", "8062", "17785",
    "18155", "96836", "96845", "99001", "101330", "111189", "95144", "96846", "96867", "95149", "119443",
    "119444", "99000", "114374", "114375", "115658", "8065", "8066", "8067", "8068",
]
CLOTH, FIELD, RAIL, FENCE, TIMBER, STONE = "look/canvas/", "field_wall", "balustrade", "fence", "town_finish/pale-wood", "rivendell/bay"
RUNS = (CLOTH, FIELD, RAIL, TIMBER, "/bay-")
STANDS = {
    ("8003", "south"): CLOTH, ("8020", "north"): TIMBER, ("96845", "north"): TIMBER,
    **{("8066", side): RAIL for side in ("north", "east", "south", "west")},
    **{("119443", side): RAIL for side in ("north", "south")},
    **{("99000", side): RAIL for side in ("north", "east", "west")}, ("99000", "south"): STONE,
    ("114374", "north"): RAIL, ("114374", "east"): FENCE, ("114374", "west"): RAIL, ("114374", "south"): STONE,
    ("115658", "north"): FIELD, ("115658", "east"): FIELD, ("115658", "south"): FIELD, ("115658", "west"): FIELD,
}
WAYS = {("8020", "north"): 8.0, ("96845", "north"): 8.0, ("99000", "south"): 8.0, ("114374", "east"): 8.0, ("114374", "south"): 8.0,
        ("115658", "north"): 8.0, ("119443", "west"): 8.0}
LAID_BY = {("8003", "south"): "18155"}
CLOSED = [side for side in STANDS if side not in WAYS]
OUTDOORS = ("8066", "99000", "114374", "119443")
STAND_IN = ([-1.0, 0.0, -0.1], [1.0, 2.0, 0.1])


def read(path):
    return json.loads(path.read_text(encoding="utf-8"))


def beside(row, rows, storeys_apart):
    out = [[], [], [], []]
    x, y, w, h = row[:4]
    for room, other in rows.items():
        if other is row or (other[4] != row[4] and not storeys_apart):
            continue
        ox, oy, ow, oh = other[:4]
        along_y = min(y + h, oy + oh) - max(y, oy) > 0.01
        along_x = min(x + w, ox + ow) - max(x, ox) > 0.01
        hits = (along_y and math.isclose(ox + ow, x), along_x and math.isclose(oy, y + h),
                along_y and math.isclose(ox, x + w), along_x and math.isclose(oy + oh, y))
        for i, hit in enumerate(hits):
            if hit:
                out[i].append(room)
    return out


def homes_at(frames, room):
    doors, homes = [""] * 4, [{}, {}, {}, {}]
    for name, frame in frames.items():
        front = frame.get("front") or {}
        if name != CITY and front.get("room") == room and front.get("dir") in SIDES:
            side = SIDES.index(front["dir"])
            doors[side] = name
            homes[side] = {"display": frame["kind"], "family": "legend", "origin": "hand", "space": name, "front": room,
                           "front_to": frame.get("entrance", ""), "door_look": "garden" if "garden" in name else "house"}
    return doors, homes


def view_of(cat, frames, frame, room):
    rows = frames[frame]["rooms"]
    row = rows[room]
    x, y, w, h = row[:4]
    near = beside(row, rows, frame == CITY)
    doors, homes = homes_at(frames, room)
    roofed = row[9] == "INDOORS" if frame == CITY else room not in OUTDOORS
    coord = cat.rooms[room]["coord"]
    return {
        "frame": frame, "space": frame, "family": "patch" if frame == CITY else "legend", "walls": "", "parents": [], "group": "",
        "cell": [int(coord[0]), int(coord[1]), row[4]], "centre": [x + w / 2, y + h / 2], "size": [w, h], "scale": row[6],
        "realised": False, "floor": row[5], "beside": near, "around": [[] for _ in range(8)], "side_door": [False] * 4,
        "door_only": doors, "homes": homes, "house": [room] if roofed else [], "outer_portal": [""] * 4, "inner_footprint": [False] * 4, "side_models": [], "incoming": [],
        "steps": {}, "paths": [], "under": [], "level": [], "deck_over": "", "under_bridge": "", "river_under": "", "deck_banks": [],
        "flow": [0.0, 0.0], "by_cell": True, "cell_rooms": [""] * 9, "ways": way_kinds.of_exits(cat.rooms[room]["exits"]),
        "edge_rooms": [[list(b)] for b in near],
    }


def frames_of_rooms():
    with gzip.open(ROOT / "data" / "world" / "edges.json.gz", "rt", encoding="utf-8") as handle:
        frames = json.load(handle)["frames"]
    out = {}
    for name, frame in frames.items():
        rows = {room: frame["rooms"][room] for room in ROOMS if room in frame["rooms"]}
        if rows:
            out[name] = dict(frame, rooms=rows)
    return out


def edge_rows(cat, frames):
    keep = Catalogue({room: cat.rooms[room] for room in ROOMS})
    overlay = Overlay.load(cat, str(ROOT))
    people = People.read(cat, str(ROOT / "data" / "world" / "people.json"))
    views = {room: view_of(cat, frames, name, room) for name, frame in frames.items() for room in frame["rooms"]}
    made = step.Step(keep, overlay, people, Layout(views))
    made.prepare()
    with mock.patch.object(per_room.plots, "every_look_worn"):
        return per_room.table(made)


def laid(cat, frames):
    table = {**edge_rows(cat, frames), "frames": frames}
    real_box = side_kits.box

    def box(name):
        return real_box(name) if (ROOT / "assets" / (name + ".glb")).is_file() else STAND_IN

    side_kits.use(table)
    world = plan_world.load_world(str(ROOT / "data" / "map"), dict.fromkeys(ROOMS, 0.0), str(OVERLAYS), None, set(), {})
    edges = side_portals.split(world, table, table["edges"], off=set(ROOMS))
    with mock.patch.dict(os.environ, {"BAKE_PIECE_WORKERS": "1"}), mock.patch.object(side_kits, "box", box), \
            mock.patch.object(side_frames.landform_field, "hill_and_dry", return_value=(set(), {})), \
            mock.patch.object(side_frames.city_fillers, "load", return_value={}), \
            mock.patch.object(side_frames.gate_assembly, "read", return_value={}):
        return side_frames.lay(str(ROOT / "data" / "map"), table, str(OVERLAYS), None, edges=edges)


def pieces_of(storeys):
    out = []
    for storey in storeys:
        for pieces in storey["result"]["pieces"].values():
            for p in pieces:
                if ":lining" not in p.mesh:
                    level = float(p.z) + storey["storey"] * LEVEL_HEIGHT
                    out.append({"frame": storey["frame"], "mesh": p.mesh, "at": (float(p.x), float(p.y)), "half": float(p.ar), "storey": storey["storey"],
                                "low": level, "top": level + float(p.h), "across": abs(math.sin(float(p.yaw))) > 0.7})
    return out


def line_of(frame, room, side):
    x, y, w, h = (CELL * v for v in frame["rooms"][room][:4])
    if side in ("east", "west"):
        return 0, x + w * (side == "east"), y, y + h
    return 1, y + h * (side == "north"), x, x + w


def along(piece, line):
    axis, _, start, end = line
    middle = piece["at"][1 - axis]
    return max(start, middle - piece["half"]), min(end, middle + piece["half"])


def on_line(pieces, line, reach):
    axis, at = line[:2]
    return [p for p in pieces if abs(p["at"][axis] - at) <= reach and along(p, line)[1] - along(p, line)[0] > 0.25]


def doubled(pieces, line):
    runs = [p for p in on_line(pieces, line, 0.4) if any(word in p["mesh"] for word in RUNS) and p["across"] == (line[0] == 0)]
    out = []
    for i, one in enumerate(runs):
        for other in runs[i + 1:]:
            (a, b), (c, d) = along(one, line), along(other, line)
            if min(b, d) - max(a, c) > 0.5 and min(one["top"], other["top"]) - max(one["low"], other["low"]) > 0.5:
                out.append((one["mesh"], one["at"], other["mesh"], other["at"]))
    return out


def widest_gap(pieces, line):
    reached, widest = line[2], 0.0
    for start, end in sorted(along(p, line) for p in on_line(pieces, line, 1.7)):
        widest, reached = max(widest, start - reached), max(reached, end)
    return max(widest, line[3] - reached)


def in_the_way(pieces, line, offset):
    middle = line[2] + offset
    near = [p for p in on_line(pieces, line, 1.0) if "/gate" not in p["mesh"]]
    floor = min((p["low"] for p in near), default=0.0)
    return [(p["mesh"], p["at"]) for p in near if p["low"] < floor + 2.0 and along(p, line)[0] < middle + 0.6 and along(p, line)[1] > middle - 0.6]


class RivendellWallSides(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.frames = frames_of_rooms()
        cls.frame_of = {room: name for name, frame in cls.frames.items() for room in frame["rooms"]}
        cls.pieces = pieces_of(laid(Catalogue.read(str(ROOT / "data" / "map")), cls.frames))

    def side(self, room, side):
        name = self.frame_of[room]
        return [p for p in self.pieces if p["frame"] == name], line_of(self.frames[name], room, side)

    def test_every_line_of_the_spec_stands_in_the_hand_layer(self):
        spec = read(SPECS / "rivendell_wall_sides.json")
        self.assertCountEqual(read(SPECS / "applied" / (NAME + ".json")), hand.stated(spec))
        layer = read(OVERLAYS / "layout_hand.json")["rooms"]
        rows = {row["room"].removeprefix("map:"): row for row in spec["rooms"]}
        for room, key in hand.stable_keys(set(rows)).items():
            with self.subTest(room=room):
                line = layer.get(key, {})
                for name, value in rows[room].get("fields", {}).items():
                    self.assertEqual({k: line.get(name, {}).get(k) for k in value}, value)
                self.assertEqual(overlay_check.patch_error(line), "")

    def test_every_side_shows_the_form_its_words_support(self):
        for (room, side), form in STANDS.items():
            with self.subTest(room=room, side=side):
                pieces, line = self.side(room, side)
                rows = self.frames[self.frame_of[room]]["rooms"]
                own = [p for p in pieces if p["storey"] == rows[LAID_BY.get((room, side), room)][4]]
                self.assertTrue(any(form in p["mesh"] for p in on_line(own, line, 1.7)))
                if form not in (STONE, TIMBER):
                    self.assertEqual([p["mesh"] for p in on_line(own, line, 0.4) if "/bay-" in p["mesh"]], [])

    def test_no_wall_lies_over_another_on_one_line(self):
        for room, side in [*STANDS, *WAYS]:
            with self.subTest(room=room, side=side):
                self.assertEqual(doubled(*self.side(room, side)), [])

    def test_one_cloth_only_between_the_track_and_the_pavilion(self):
        pieces, line = self.side("8003", "south")
        self.assertEqual({p["storey"] for p in on_line(pieces, line, 0.4) if CLOTH in p["mesh"]}, {self.frames[CITY]["rooms"]["18155"][4]})

    def test_every_closed_side_is_closed(self):
        for room, side in CLOSED:
            with self.subTest(room=room, side=side):
                self.assertLess(widest_gap(*self.side(room, side)), 1.2)

    def test_every_way_is_open(self):
        for (room, side), offset in WAYS.items():
            with self.subTest(room=room, side=side):
                self.assertEqual(in_the_way(*self.side(room, side), offset), [])


if __name__ == "__main__":
    unittest.main()
