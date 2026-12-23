"""What a way is drawn as (facts.json way.style): the hand's line, then the laid stone floor of a room under a roof or in rock, then the terrain;
and the shader's side of it, a paved way over laid stone drawn as the bare floor.

    python3 -m unittest tests.test_way_style
"""
import json
import os
import re
import shutil
import tempfile
import unittest

from bake.room_rules.room_facts import facts, presentation
from bake.ways import way_receipts
from tests import test_room_facts as made

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CASES = os.path.join(ROOT, "tests", "fixtures", "parity", "way_style.json")
SHADER = os.path.join(ROOT, "src", "runtime", "world", "shaders", "terrain_body.gdshaderinc")
ROAD_LINES = os.path.join(ROOT, "src", "shared", "rooms", "road_lines.gd")
FLOOR_KINDS = os.path.join(ROOT, "data", "floor_kinds.json")
PAVING_KIND, CITY_GROUND = 0, 3


def read(path):
    with open(path, encoding="utf-8") as handle:
        return handle.read()


def pair_records(case):
    tmp = tempfile.mkdtemp(prefix="way_style_")
    try:
        rooms = {1: ["201", "West Hall", "Nowhere", case["west_room"]["terrain"], (0, 0, 0), {"east": [2]}, {"east": ["EXIT", "ROAD"]}, "A place."],
                 2: ["202", "East Hall", "Nowhere", case["east_room"]["terrain"], (1, 0, 0), {"west": [1]}, {"west": ["EXIT", "ROAD"]}, "A place."]}
        made.write_map(os.path.join(tmp, "map"), rooms)
        made.write_project(os.path.join(tmp, "project"))
        w = made.world(tmp)
        w.overlay.data["rooms"]["1"] = case["west_room"]["patch"]
        w.overlay.data["rooms"]["2"] = case["east_room"]["patch"]
        return facts.room_of(w, "1"), facts.room_of(w, "2")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


class Style(unittest.TestCase):
    def test_every_case_from_both_rooms(self):
        for case in json.loads(read(CASES))["cases"]:
            with self.subTest(case["name"]):
                west, east = pair_records(case)
                self.assertEqual(west["exits"]["east"]["road"]["style"], case["west_style"])
                self.assertEqual(east["exits"]["west"]["road"]["style"], case["east_style"])
                here, there = west["roads"]["east"], east["roads"]["west"]
                self.assertEqual((here["style"], here["partner_style"]), (case["west_style"], case["east_style"]))
                self.assertEqual((there["style"], there["partner_style"]), (case["east_style"], case["west_style"]))
                self.assertAlmostEqual(here["edge_width"], case["edge_width"])
                self.assertAlmostEqual(there["edge_width"], case["edge_width"])

    def test_the_hands_lines_over_a_laid_floor_are_told_as_they_stand(self):
        hall = {"sky": "underground", "materials": {"floor": "marble"}}
        for line, field, asked in (({"trodden": {"east": "trail"}}, "trodden", {"east": "trail"}), ({"road_style": "dirt"}, "road_style", "dirt"),
                                   ({"road_style": "paved"}, "road_style", "paved")):
            with self.subTest(field=field, asked=asked):
                west, east = pair_records({"west_room": {"terrain": "ROAD", "patch": {**hall, **line}}, "east_room": {"terrain": "ROAD", "patch": hall}})
                self.assertEqual(way_receipts.answer(field, asked, west, {}, {})[0], "taken")
                other = {"east": "gravel"} if field == "trodden" else "gravel"
                self.assertEqual(way_receipts.answer(field, other, west, {}, {})[0], "moved")
                self.assertEqual(east["exits"]["west"]["road"]["style"], "paved")

    def test_a_line_on_one_side_leaves_the_rooms_road_line_to_the_others(self):
        patch = {"sky": "underground", "materials": {"floor": "marble"}, "trodden": {"east": "trail"}}
        west, _east = pair_records({"west_room": {"terrain": "ROAD", "patch": patch}, "east_room": {"terrain": "ROAD", "patch": {}}})
        self.assertEqual(way_receipts.answer("road_style", "dirt", west, {}, {})[0], "waiting")


def expression(source):
    source = " ".join(source.split())
    depth = 0
    for at, sign in enumerate(source):
        depth += (sign == "(") - (sign == ")")
        if sign == "?" and depth == 0:
            nested, inner = 0, 0
            for end in range(at + 1, len(source)):
                inner += (source[end] == "(") - (source[end] == ")")
                if inner == 0 and source[end] == "?":
                    nested += 1
                elif inner == 0 and source[end] == ":":
                    if nested == 0:
                        return "(%s if %s else %s)" % (expression(source[at + 1:end]), expression(source[:at]), expression(source[end + 1:]))
                    nested -= 1
    return re.sub(r"!(?!=)", " not ", source.replace("&&", " and ").replace("||", " or ")).strip()


def assigned(shader, name):
    return re.search(r"\b%s = (.*?);" % name, shader, re.S).group(1)


def returned(shader, name):
    return re.search(r"\b%s\(\) \{\s*return (.*?);" % name, shader, re.S).group(1)


def drawn(shader, style, floor_kind, terrain_type=CITY_GROUND):
    scope = {"terrain_type": terrain_type, "culture_floor": 0, "floor_kind": floor_kind, "pass_style": style, "ground": "the floor",
             **{name: None for name in ("p", "street_at", "SETT_COLOUR", "pixel", "pass_relief", "arm_width", "across", "nearest", "ruts", "pass_water")},
             "road_cobbles_lay": lambda: None, "cobbles": lambda *_given: "setts", "track": lambda *_given: "a track"}
    for question in ("floor_is_street", "floor_is_laid_by_hand", "floor_takes_no_setts"):
        if re.search(r"bool %s\(\)" % question, shader):
            scope[question] = lambda question=question: eval(expression(returned(shader, question)), {}, scope)
    scope["on_street"] = eval(expression(assigned(shader, "bool on_street")), {}, scope)
    return eval(expression(assigned(shader, "vec3 pass_surface")), {}, scope)


class DrawnFloor(unittest.TestCase):
    def setUp(self):
        self.shader = re.sub(r"//[^\n]*", "", read(SHADER))
        self.kinds = {"flagstones": PAVING_KIND, **json.loads(read(FLOOR_KINDS))["kinds"]}
        self.styles = {name: float(value) for name, value in re.findall(r'"(\w+)": ([\d.]+)', re.search(r"STYLE_IDS.*?\{(.*?)\}", read(ROAD_LINES)).group(1))}

    def test_a_paved_way_over_every_laid_stone_draws_the_floor(self):
        for floor in presentation.LAID_STONE:
            with self.subTest(floor):
                self.assertEqual(drawn(self.shader, self.styles["paved"], self.kinds[floor]), "the floor")

    def test_a_paved_way_over_a_floor_laid_by_hand_draws_the_floor(self):
        for floor in ("planks", "rushes"):
            with self.subTest(floor):
                self.assertEqual(drawn(self.shader, self.styles["paved"], self.kinds[floor]), "the floor")

    def test_a_floor_laid_by_hand_is_not_a_stone_street(self):
        for floor in ("planks", "rushes"):
            with self.subTest(floor):
                scope = {"terrain_type": CITY_GROUND, "culture_floor": 0, "floor_kind": self.kinds[floor]}
                self.assertFalse(eval(expression(returned(self.shader, "floor_is_street")), {}, scope))

    def test_the_check_tells_a_track_and_setts_from_the_floor(self):
        for style in ("trail", "dirt", "gravel"):
            self.assertEqual(drawn(self.shader, self.styles[style], PAVING_KIND), "a track")
        self.assertEqual(drawn(self.shader, self.styles["paved"], self.kinds["earth"]), "setts")
        blind = self.shader.replace("floor_kind == 6", "floor_kind == 60")
        self.assertEqual(drawn(blind, self.styles["paved"], self.kinds["marble"]), "setts")


if __name__ == "__main__":
    unittest.main()
