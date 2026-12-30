import json
import re
import unittest
from pathlib import Path

from bake.room_rules.side_records import split_way
from bake.shared import surface_rank
from bake.side_pieces import side_portals
from tools.house_lab import plot_houses

ROOT = Path(__file__).resolve().parents[1] / "data"
LIFT = surface_rank.offset("cover")
FLOOR = 9.2
EXITS = {
    11579: {"north": 11581, "east": 11584, "down": 11578},
    11581: {"north": 11541, "south": 11579, "east": 11582, "west": 11539},
    11582: {"north": 11542, "south": 11584, "east": 11583, "west": 11581, "down": 11528},
    11583: {"west": 11582, "up": 11586, "down": 11528},
    11584: {"north": 11582, "east": 11527, "west": 11579, "down": 11580},
    11586: {"north": 11588, "east": 11587, "west": 11585, "down": 11583},
    11585: {"east": 11586, "down": 11529}, 11587: {"west": 11586, "down": 11846}, 11588: {"south": 11586, "down": 12063}}
FALLS = {(11581, "west"), (11584, "east"), (11586, "north"), (11585, "down"), (11587, "down"), (11588, "down")}
OVER = {
    "house": ("mume:3370452", "mume:1505020"),
    "shop": ("mume:13998700", "mume:8262753"),
    "inn": ("mume:4289277", "mume:7045573"),
}


def read(path):
    return json.loads((ROOT / path).read_text(encoding="utf-8"))


def corners(piece):
    size = piece["size"]
    points = piece.get("points") or [[x * size[0] / 2, y * size[1] / 2, z * size[2] / 2] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    return [[a + b for a, b in zip(piece["origin"], point, strict=True)] for point in points]


class RoofWalkTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.walks = read("house_kit/roof_walks.json")["rooms"]
        cls.walked = read("house_kit/plot_houses.json")["walked"]
        cls.rooms = {int(number): (key, body) for key, number, body in re.findall(
            r"^room (\S+)\nid (\d+)\n(.*?)(?=^room |\Z)", (ROOT / "map/rooms/011.txt").read_text(encoding="utf-8"), re.M | re.S)}

    def exits(self, room):
        found = {}
        for part in re.split(r"^exit ", self.rooms[room][1], flags=re.M)[1:]:
            to = re.search(r"^  to (\d+)$", part, re.M)
            if to:
                found[part.split("\n")[0]] = (int(to[1]), set(re.findall(r"^  (?:exit|door)flag (\S+)$", part, re.M)))
        return found

    def test_the_roofs_join_at_the_eaves_or_span_the_street(self):
        layer = read("overlays/layout_hand.json")["rooms"]
        self.assertEqual({self.rooms[room][0] for room in EXITS}, set(self.walks))
        for room, exits in EXITS.items():
            key = self.rooms[room][0]
            self.assertEqual(self.walks[key]["room"], str(room))
            here = layer[key]
            for way, axis in (("east", 0), ("north", 1)):
                if exits.get(way) not in EXITS:
                    continue
                there = layer[self.rooms[exits[way]][0]]
                a, b = here["local"]["at"], there["local"]["at"]
                self.assertEqual((a[1 - axis], a[2]), (b[1 - axis], b[2]))
                width = sum(row.get("size", {}).get("cells", [1, 1])[axis] for row in (here, there)) / 2
                if self.walks[key].get("beams") == way:
                    width += layer[self.rooms[exits["down"]][0]]["size"]["cells"][axis]
                self.assertEqual(b[axis] - a[axis], width, (room, way))

    def test_every_way_and_every_fall_leads_where_it_did(self):
        for room, wanted in EXITS.items():
            found = self.exits(room)
            self.assertEqual({way: to for way, (to, _) in found.items()}, wanted, room)
            for way, (_, flags) in found.items():
                self.assertEqual({"FALL", "DAMAGE"} <= flags, (room, way) in FALLS, (room, way))

    def test_the_hatch_stays_hidden_from_both_sides(self):
        self.assertTrue({"DOOR", "HIDDEN"} <= self.exits(11584)["down"][1])
        self.assertTrue({"DOOR", "HIDDEN"} <= self.exits(11580)["up"][1])
        self.assertNotIn("ways", self.walks[self.rooms[11584][0]])

    def test_a_ladder_stands_only_where_a_way_goes_down(self):
        for key, row in self.walks.items():
            ladder = row.get("ladder")
            if ladder:
                self.assertEqual(self.exits(int(row["room"]))["down"][0], {"11583": 11528, "11586": 11583}[row["room"]], key)
                x, z = row["ways"]["down"]
                self.assertEqual((x < 0, z > 0), (ladder["side"] == "west", ladder["side"] == "south"), key)

    def test_a_one_way_arriving_from_a_roof_is_closed_wall_at_street_level(self):
        roofs = split_way.walked_roofs()
        self.assertEqual(roofs, {row["room"] for row in self.walks.values()})
        gate = {"arch": "wallkits/numenorean/gate", "drawn": "wallkits/numenorean/gate", "family": "worked", "file": "wallkits/numenorean/gate", "kit": "numenorean",
                "of": "gate", "opening": {"depth": 1.1, "height": 2.6, "shape": "square", "width": 1.1}, "piece": "gate"}
        way = {"a": "11541", "b": "11581", "class_pair": "city>city/level", "dir_a": "south", "dir_b": "north", "key": "11541:south|11581:north", "kind": "open",
               "kind_by": "exit with nothing on the line", "one_way": True, "one_way_kind": "climb-one-side", "exit_a": False, "exit_b": True, "high_face": "b",
               "passage": "level", "way_kind": "open", "doorway": gate, "doorway_prop": {"kind": "gate", "state": "whole"},
               "arch": {"kind": "gate"}, "kit_a": {"kit": "numenorean", "built": True}, "kit_b": {"kit": "numenorean", "built": False}}
        table = {"frames": {"space:tharbad": {"rooms": {"11541": [0.0, 0.0, 1.0, 1.0, 0], "11581": [0.0, 1.0, 1.0, 1.0, 2]}}}, "edges": [way]}
        faces = {e["a"]: e for e in side_portals.split({"rooms": {}}, table, [way], set())}
        self.assertEqual(faces["11541"]["kind"], "closed")
        for field in ("doorway", "doorway_prop", "arch", "door", "portal", "one_way"):
            self.assertNotIn(field, faces["11541"], field)
        self.assertEqual((faces["11581"]["kind"], "doorway" in faces["11581"]), ("open", True))
        down = dict(way, exit_a=True, exit_b=False)
        self.assertFalse(split_way.from_walked_roof(down, "a"))
        self.assertFalse(split_way.from_walked_roof(dict(way, a="11540", b="11539"), "a"))

    def test_the_kit_roof_lies_under_the_walk(self):
        designs = [name for name in plot_houses.stored(plot_houses.OUT) if "-walk" in name]
        self.assertEqual(len(designs), len(OVER))
        layer = read("overlays/layout_hand.json")["rooms"]
        for kind, (home, walk) in OVER.items():
            base = layer.get(home, {}).get("local", {}).get("at", layer[walk]["local"]["at"])
            top = layer[walk]["local"]["at"]
            east, south = (base[0] - top[0]) * 16, (top[1] - base[1]) * 16
            width, depth = layer[walk].get("size", {}).get("cells", [1, 1])
            name, = (name for name in designs if name.startswith(kind + "-") and f"-{self.walked[home]['roof']}-" in name)
            design = plot_houses.built(name)
            self.assertTrue(design["walked"])
            rise = self.walks[walk].get("rise", 0.0)
            ladder = self.walks[walk].get("ladder", {})
            for piece in design["placements"]:
                self.assertNotEqual(piece["part"], "roof_parapet")
                self.assertFalse(piece["part"].startswith("chimney"), piece["key"])
                if piece["layer"] != "roof":
                    continue
                for x, y, z in corners(piece):
                    if ladder.get("side") == "west":
                        rail_face = -8.0 - ladder["out"] + 0.07
                        self.assertGreater(x + east, rail_face, (home, piece["key"]))
                    out = max(abs(x + east) / width, abs(z + south) / depth) / 8.0
                    if out <= 1.0:
                        self.assertLess(y, FLOOR + LIFT + rise * (1.0 - out), (home, piece["key"]))


if __name__ == "__main__":
    unittest.main()
