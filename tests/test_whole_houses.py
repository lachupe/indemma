# reads: world
from __future__ import annotations

import itertools
import json
import math
import re
import sys
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
PLOTS = ROOT / "data/house_kit/plots"
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

from bake.edges import frames as edge_frames  # noqa: E402
from bake.room_rules.room_facts.layout import Layout  # noqa: E402
from bake.room_rules.side_records import geometry  # noqa: E402
from bake.shared import manifest, outer_crowns  # noqa: E402
from bake.shared.grid import CELL_UNITS  # noqa: E402
from bake.tools import place_walls_census  # noqa: E402
from bake.ways import way_records  # noqa: E402
from tools import house_drawers  # noqa: E402
from tools.house_lab import checks, door_view, floor_water, homes, laid_town, split_boards, whole_houses, whole_plan, whole_record, whole_size  # noqa: E402

STEP, JOINT = 0.1, 0.02
SIDES = {"north": (0, -1), "south": (0, 1), "east": (1, 1), "west": (1, -1)}
OPPOSITE = {"west": "east", "east": "west", "north": "south", "south": "north"}
CLOSING = {"bay_recess", "wall", "wall_half", "plain_end", "window", "blind_glass", "window_pane", "post_outside", "post", "door", "gate", "plinth", "sill_beam"}
ROOFING = {"roof_plane", "gable", "thatch_eave", "mono_wall"}
GLASS = "glass"
CENTIMETRE = 0.01
CELL_EDGE = 8.0
PIPE_BEHIND, PIPE_ASIDE, PIPE_THICK = 0.38, 0.22, 0.07
LEAF = re.compile(r"leaf|barn-door/(left|right)|stable-door/(left|right)")
WOOD = r"wood|plank|board|log"
SAYS = {
    "kind": {"tavern": r"tavern|\bbar\b|\binn\b"}, "wall_material": {"plank": WOOD, "log": r"\blog|\btrees\b", "stone": r"stone", "plaster": r"plaster|daub"}, "lining_material": {"plank": WOOD, "log": WOOD, "stone": r"stone", "plaster": r"plaster|daub"},
    "roof_cover": {"thatch": r"thatch|straw", "shingle": r"shingle", "slate": r"slate", "tile": r"tile"}, "roof_ends": {"gable": r"peaked|gable"}, "roof_form": {"low": r"\blow\b"},
    "wall_colour": r"white|grey|brown|paint|\bred\b", "lining_colour": r"white|grey|brown|paint", "wall_pattern": r"plank|board|log|post|beam", "tall": r"small|low|high|large|claustrophobic",
    "state": r"kept|spotless|clean|tidy|neat|comfortabl|worn|\bold\b|sagging|crumbled|disrepair|chewed|\bdirty\b|\brot(ted)?\b|abandoned|run-down|broken down|dilapidated|\bdecay\b|\bdusty\b|\bcracks\b|\bcracked\b|all that remains|taken its toll",
    "hearth": r"fireplace|hearth|chimney", "shelves": r"shel(f|ves)|cabinet|pantry", "beams": r"\bbeams?\b|\brafters\b|\broof timbers\b",
    "body": r"\bsmall\b|\blength\b|\bnarrow\b|\btiny\b|\blittle\b", "size": r"\bsmall\b|\blength\b|\btiny\b|\blittle\b", "door": r"door", "shutters": r"shutter|simple|sparse", "roof_broken": r"roof.*damaged|\bholes?\b",
}
COUNT_OF = {"no": 0, "a": 1, "one": 1, "two": 2, "three": 3, "four": 4}
WINDOWS_COUNTED = re.compile(r"\b(no|a|one|two|three|four)\b(?:,? (?:small|large|narrow|little|round|square|tiny|picture))* windows?\b")


def boxes(rows: list[dict], parts: set[str]) -> list[tuple]:
    return [checks.extents(row) for row in rows if row["part"] in parts and row["shape"] == "box"]


def on_side(box: tuple, side: str, reach: float) -> bool:
    across, sign = SIDES[side]
    low, high = (box[2], box[5]) if across == 0 else (box[0], box[3])
    return min(low * sign, high * sign) < reach + 0.1 and max(low * sign, high * sign) > reach - 0.5


def reach(plan: dict, side: str) -> float:
    return whole_plan.Body(*plan["body"]).line(side)


def drawn_boxes(plan: dict) -> list[tuple[str, tuple]]:
    rows = plan["placements"] + plan["miniature_ground"] + [row for part in plan.get("doors", ()) for row in part["ground"]]
    return [(row["key"], tuple(edge * drawn_at(plan) for edge in checks.extents(row))) for row in rows]


def holes(plan: dict, ground: list[dict], side: str) -> set[tuple[int, int]]:
    at = SIDES[side][0]
    spans = [(box[at * 2], box[at * 2 + 3], box[1], box[4]) for box in boxes(ground, CLOSING) if on_side(box, side, reach(plan, side))]
    low, high = whole_plan.Body(*plan["body"]).reach(side)
    return {(along, up) for along in range(round(low / STEP) + 1, round(high / STEP)) for up in range(2, int((plan["wall_top"] - 0.05) / STEP))
            if not any(a - JOINT <= along * STEP <= b + JOINT and foot - 1e-3 <= up * STEP <= head + 1e-3 for a, b, foot, head in spans)}


def faces_of(edge: str) -> list[tuple[str, str]]:
    """The (room, side) of each face of an edge; the free rest of a side is named rest:SIDE/ROOM#N."""
    faces = [face for face in edge.removeprefix("rest:").split("|") if face]
    return [(face.split("/")[1].split("#")[0], face.split("/")[0]) if "/" in face else tuple(face.split(":")) for face in faces]


def split_open(room: str, plan: dict, side: str) -> set[tuple[int, int]]:
    """The points a gap between split boards leaves open, no wider than the widest split."""
    form = whole_plan.forms()[room]
    if "splits" not in form or reach(plan, side) == CELL_EDGE:
        return set()
    return {(along, up) for gap in split_boards.gaps(form["key"], side, whole_plan.Body(*plan["body"]), plan["wall_top"], form["splits"]["is"])
            for along in range(math.ceil(gap.low / STEP), math.floor(gap.high / STEP) + 1) for up in range(math.ceil(gap.foot / STEP), math.floor(gap.head / STEP) + 1)}


def in_next_wall(plan: dict, row: dict, side: str) -> bool:
    """A corner piece within the thickness of the wall round the corner."""
    return row["key"].startswith("post/") and any(other != side and sign * row["origin"][0 if across else 2] - row["size"][0 if across else 2] / 2 >= plan["inside"][whole_plan.Body._fields.index(other)]
                                                  for other, (across, sign) in SIDES.items())


def drawn_at(plan: dict) -> float:
    return plan.get("scale", 1.0)


def foot_sides(site: whole_houses.Site, plans: dict, outsides: dict):
    for room, drawn in plans.items():
        joined = site.touch(room)
        yield drawn, tuple(side for side in SIDES if side not in joined)
    for drawn in outsides.values():
        if drawn["key"].count("-") <= 1:
            yield drawn, tuple(SIDES)


def cells(plan: dict) -> list[float]:
    """The size a house is planned at: that of its room in the measure of the people in it."""
    return [size / drawn_at(plan) for size in plan["size"]]


def drawn_way(plan: dict, way: whole_plan.Way) -> whole_plan.Way:
    return way._replace(at=way.at * drawn_at(plan), width=way.width * drawn_at(plan), height=way.height * drawn_at(plan))


def in_doorway(point: tuple[int, int], way: whole_plan.Way) -> bool:
    return abs(point[0] * STEP - way.at) <= way.width / 2 + 1e-3 and point[1] * STEP <= way.height + 1e-3


def side_rows(plan: dict, side: str) -> list[dict]:
    return [plan["miniature_ground"][at] for at in plan["frames"][whole_plan.ROOM][side]["rows"]]


def windows_of(rows: list[dict], side: str) -> list[tuple[float, float]]:
    across, sign = SIDES[side]
    turn = -sign if across else sign
    return sorted((round(turn * row["origin"][2 if across else 0], 2), row["origin"][1]) for row in rows if row["part"] == "blind_glass" and row["key"].startswith(f"{side}/"))


def plan_ridge(form: dict, room: str, sides: list[dict]) -> str:
    shown, kept = whole_houses.ways_of(sides, room, (1.0, 1.0))
    return whole_plan.ridge_of(form, (shown or kept)[0].side)


def roof_pending(asked: str | None, seen: str, baked: str, current: str) -> bool:
    return asked == "roofed" and seen in ("open", "underground") and bool(re.fullmatch("[0-9a-f]{64}", baked)) and baked != current


class Refusals(unittest.TestCase):
    ROOM = next(iter(whole_plan.forms()))

    def test_a_roof_waits_only_for_a_world_baked_before_the_reading(self):
        for seen in ("open", "underground"):
            self.assertTrue(roof_pending("roofed", seen, "a" * 64, "b" * 64))
            self.assertFalse(roof_pending("roofed", seen, "b" * 64, "b" * 64))
            self.assertFalse(roof_pending("roofed", seen, "", "b" * 64))
            self.assertFalse(roof_pending(None, seen, "a" * 64, "b" * 64))

    def way(self, side: str, **more) -> dict:
        return {"faces": {"a": {"room": self.ROOM, "dir": side, "exit": True, "window": {"at": [0.0, 8.0], "width": 2.0, "height": 2.7}} | more}, "leaf": {"kind": "none"}}

    def test_a_stair_two_ways_on_a_wall_and_a_way_without_a_doorway_are_refused(self):
        for rows, words in (([self.way("up")], "no stair"), ([self.way("north"), self.way("north")], "two ways"), ([self.way("north", window=None)], "no doorway")):
            with self.subTest(words=words), self.assertRaisesRegex(whole_houses.NoHouse, words):
                whole_houses.ways_of(rows, self.ROOM, (1.0, 1.0))

    def test_a_doorway_is_measured_over_the_cells_of_its_room(self):
        """A record tells its place in the room's own frame, east and north, and the game stretches that frame over the room."""
        for side, at, along in (("west", [-8.0, -2.0], 4.0), ("east", [8.0, 1.0], -2.0), ("north", [3.0, 8.0], 4.5), ("south", [-1.0, -8.0], -1.5)):
            with self.subTest(side=side):
                row = self.way(side, window={"at": at, "width": 2.0, "height": 2.7})
                (way,), _ = whole_houses.ways_of([row], self.ROOM, (1.5, 2.0))
                self.assertEqual((way.at, way.width, way.window), (along, 2.0, (*at, 2.0, 2.7)))

    def test_a_neighbour_without_a_form_is_refused(self):
        rooms = {room: {"rooms": {room: []}} for room in whole_plan.forms()}
        rooms[self.ROOM]["rooms"]["a stranger"] = []
        with mock.patch.object(whole_plan, "shared", return_value=[]), self.assertRaisesRegex(whole_houses.NoHouse, "a stranger"):
            whole_houses.Site(rooms, [], {}, {})

    def test_rooms_not_side_by_side_from_west_to_east_are_refused(self):
        whole_houses.one_row({"a": [1.0, 0.0, 1.0, 1.0], "b": [2.0, 0.0, 1.0, 1.0]}, ["b", "a"])
        for name, other in (("north and south", [1.0, 1.0, 1.0, 1.0]), ("offset", [2.0, 0.5, 1.0, 1.0]), ("apart", [3.0, 0.0, 1.0, 1.0])):
            with self.subTest(name=name), self.assertRaisesRegex(whole_houses.NoHouse, "one west to east row"):
                whole_houses.one_row({"a": [1.0, 0.0, 1.0, 1.0], "b": other}, ["a", "b"])

    def test_a_doorway_on_the_land_stands_in_the_wall_of_the_one_room_that_holds_it(self):
        spans = [(whole_plan.Seen("649", (1.0, 1.0)), 6.0), (whole_plan.Seen("650", (1.0, 1.0)), 4.0)]
        for side, at, room in (("north", -2.0, "649"), ("south", 3.0, "650"), ("west", 0.0, "649"), ("east", 0.0, "650")):
            with self.subTest(side=side, at=at):
                door = whole_plan.Way(side, at, 1.2, 2.2)
                self.assertEqual(whole_plan.doorways_held([door], spans, 10.0), {"649": [], "650": []} | {room: [door]})
        for at in (1.0, 5.0):
            with self.subTest(at=at), self.assertRaisesRegex(whole_plan.NoPlan, "no one room"):
                whole_plan.doorways_held([whole_plan.Way("north", at, 1.2, 2.2)], spans, 10.0)

    def test_a_leaf_in_a_doorway_said_to_be_empty_is_refused(self):
        with self.assertRaisesRegex(whole_plan.NoPlan, "nothing hangs"):
            whole_plan.door_rows({"door": {"is": "empty"}}, "north", whole_plan.Way("north", 0.0, 2.0, 2.7, leaf=True), 8.0)

    def test_a_stair_outside_the_walls_of_the_house_is_refused(self):
        plan = {"inside": [2.0, 2.0, 3.0, 2.0], "size": [1.0, 1.0]}
        offsets = [-1.0, -0.5, 1.0, 0.5]
        held = {"at": [0.0, 2.0], "footprint_off": offsets, "opening_off": offsets}
        whole_houses.ends_held(self.ROOM, plan, {"down": held})
        for moved in ({"at": [0.0, -2.0]}, {"footprint_off": [-1.0, -0.5, 1.0, 1.5]}, {"opening_off": [-2.5, -0.5, 1.0, 0.5]}):
            with self.subTest(moved=moved), self.assertRaisesRegex(whole_houses.NoHouse, "inside the walls"):
                whole_houses.ends_held(self.ROOM, plan, {"down": held | moved})

    def test_a_window_that_would_tell_of_a_way_kept_back_is_refused(self):
        body = whole_plan.Body(8.0, 8.0, 8.0, 8.0)
        with self.assertRaises(whole_plan.NoPlan):
            whole_plan.spots(1, body, "north", [], [whole_plan.Way("north", 0.0, 2.0, 2.7)], whole_plan.INSIDE_WINDOW)


class SharedSides(unittest.TestCase):
    def test_rounded_cell_depths_exclude_only_the_two_faces_of_the_join(self):
        rooms = {"upper": [0, 0.4063, 0.4468, 0.4062], "lower": [0, 0, 0.4468, 0.4063]}
        plans = {room: {"scale": 0.65, "body": [3.575, 3.575, 3.25, 3.25], "size": rect[2:]} for room, rect in rooms.items()}
        outside = {"key": "whole-cottage"}
        site = mock.Mock(spec=whole_houses.Site)
        site.touch.side_effect = lambda room: whole_houses.touching(rooms, room)
        with mock.patch.object(whole_plan, "forms", return_value=plans):
            upper, lower, land = foot_sides(site, plans, {"upper": outside})
        self.assertEqual(set(upper[1]), set(SIDES) - {"south"})
        self.assertEqual(set(lower[1]), set(SIDES) - {"north"})
        self.assertEqual(set(land[1]), set(SIDES))

    def test_every_wall_and_post_ends_at_the_line_of_each_touching_side(self):
        for room in ("649", "1390"):
            for touch in (*((side,) for side in SIDES), ("east", "north"), ("north", "west")):
                plan = whole_plan.inside(room, (1.0, 1.0), [whole_plan.Way(OPPOSITE[touch[0]], 0.0, 2.0, 2.5, (0.0, 8.0, 2.0, 2.5))], [], touch)
                free = [side for side in SIDES if side not in touch]
                posts = [row for row in plan["miniature_ground"] if row["key"].startswith("post/")]
                self.assertTrue(posts)
                for side in touch:
                    with self.subTest(room=room, touch=touch, side=side):
                        over = [row["key"] for row in plan["miniature_ground"] if self.out(row, side) > CELL_EDGE + 1e-3]
                        self.assertEqual(over, [])
                for side in free:
                    with self.subTest(room=room, touch=touch, free=side):
                        self.assertTrue(any(self.out(row, side) > CELL_EDGE + whole_plan.STANDS_OUT - 0.05 for row in posts))

    def test_a_post_over_the_line_is_cut_at_that_line_on_the_axis_of_its_side(self):
        body = whole_plan.Body(8.0, 8.0, 8.0, 8.0)
        for touch in (*((side,) for side in SIDES), ("east", "north"), ("north", "west")):
            for x in (-7.9, 7.9):
                for z in (-7.9, 7.9):
                    row = {"key": "post/vertex/0,0", "shape": "box", "yaw": 0.0, "pitch": 0.0, "roll": 0.0, "origin": [x, 2.0, z], "size": [0.6, 4.0, 0.6]}
                    for own in ("north" if z < 0 else "south", "west" if x < 0 else "east"):
                        cut = whole_plan.trimmed(row, own, body, touch)
                        for side in SIDES:
                            with self.subTest(touch=touch, x=x, z=z, own=own, side=side):
                                over = self.out(row, side)
                                self.assertAlmostEqual(self.out(cut, side), min(over, CELL_EDGE) if side in touch else over, places=3)

    def out(self, row: dict, side: str) -> float:
        across, sign = SIDES[side]
        box = checks.extents(row)
        return max(box[2] * sign, box[5] * sign) if across == 0 else max(box[0] * sign, box[3] * sign)


class BesideAModelsWall(unittest.TestCase):
    """A whole house on a side whose baked wall is a building model's, seen from inside that building alone: the barn 110385 north of the farmhouse room 121575."""
    BARN, FARMHOUSE, SHARED, REST, WEST = "110385", "121575", "110385:south|121575:north", "rest:south/110385#0", "110311:east|110385:west"
    PANEL = 2.0

    @classmethod
    def setUpClass(cls):
        cls.head, records = place_walls_census.read_pieces(str(laid_town.WORLD / "side_pieces.bin"))
        edges = {cls.head["edges"].index(key): key for key in (cls.SHARED, cls.REST, cls.WEST)}
        tile = float(cls.head["tile"])
        found = [i for i, edge in enumerate(records["edge"].tolist()) if edge in edges]
        cls.pieces = []
        for i in found:
            row = records[i]
            tx, ty = next((tx, ty) for tx, ty, first, count, _frame, _storey in cls.head["tiles"] if first <= i < first + count)
            cls.pieces.append({"edge": edges[int(row["edge"])], "role": cls.head["roles"][int(row["role"]) & 0x7F], "mesh": str(cls.head["meshes"][int(row["mesh"])]),
                "x": tx * tile + float(row["x"]) / 65535 * tile, "y": ty * tile + float(row["y"]) / 65535 * tile, "ahead": math.cos(float(row["yaw"]) / 65535 * math.tau)})
        cls.rects = house_drawers.Baked(str(laid_town.WORLD.parents[1])).plain_frames["space:large-farmhouse"]["rooms"]
        cls.plan = whole_houses.plan_of(next(row for row in whole_houses.stored() if row["rooms"] == [cls.BARN]))

    def line(self) -> tuple[float, float, float]:
        west, south, wide = (float(value) * 2 * CELL_EDGE for value in self.rects[self.BARN][:3])
        return west, west + wide, south

    def test_the_wall_belongs_to_the_farmhouse_alone(self):
        listed = self.head["inside_only"][self.SHARED]
        self.assertIn(self.FARMHOUSE, listed)
        self.assertNotIn(self.BARN, listed)
        self.assertNotIn(self.REST, self.head["inside_only"])
        self.assertNotIn(self.WEST, self.head["inside_only"])

    def test_the_farmhouse_s_own_face_closes_its_whole_stretch(self):
        west, _east, _south = self.line()
        own = [piece for piece in self.pieces if piece["edge"] == self.SHARED and piece["role"] in ("kit_wall", "kit_lining") and piece["ahead"] < 0]
        self.assertTrue(own and all("/stone-" in piece["mesh"] for piece in own))
        other = [piece for piece in self.pieces if piece["edge"] == self.SHARED and piece["ahead"] > 0]
        self.assertTrue(other and all("/board-" in piece["mesh"] for piece in other))
        ends = sorted((round(piece["x"] - west - self.PANEL), round(piece["x"] - west + self.PANEL)) for piece in own)
        self.assertEqual(ends, [(0, 4), (4, 8), (8, 12), (12, 16)])
        self.assertEqual(float(self.rects[self.FARMHOUSE][2]) * 2 * CELL_EDGE, 16.0)

    def test_the_doorway_of_the_barn_stands_where_its_gate_is_baked(self):
        _west, _east, south = self.line()
        middle = south + float(self.rects[self.BARN][3]) * CELL_EDGE
        gate = [middle - piece["y"] for piece in self.pieces if piece["edge"] == self.WEST and "gate" in piece["mesh"]]
        self.assertEqual(len(gate), 1)
        self.assertAlmostEqual(gate[0], 4.0, places=2)
        record = way_records.read_sides(way_records.path_in(laid_town.WORLD))[self.WEST]
        (way,), _ = whole_houses.ways_of([record], self.BARN, self.plan["size"])
        self.assertAlmostEqual(way.at, gate[0], places=2)
        other = next(face["window"]["at"] for face in record["faces"].values() if face["room"] != self.BARN)
        beside = next(self.rects[face["room"]] for face in record["faces"].values() if face["room"] != self.BARN)
        self.assertAlmostEqual(middle - ((beside[1] + beside[3] / 2) * 2 * CELL_EDGE + other[1] * beside[3]), gate[0], places=2)
        stands = [box for row in side_rows(self.plan, "west") if row["key"].endswith("/lintel") for box in [checks.extents(row)]]
        self.assertTrue(stands)
        for box in stands:
            self.assertAlmostEqual((box[2] + box[5]) / 2, gate[0], places=2)
        hole = {along * STEP for along, up in holes(self.plan, self.plan["miniature_ground"], "west") if up * STEP < 2.0}
        self.assertAlmostEqual((min(hole) + max(hole)) / 2, gate[0], delta=STEP)
        self.assertEqual(self.plan["frames"][whole_plan.ROOM]["west"]["way"], [-8.0, -2.667, 2.0, 2.7])

    def test_the_farmhouse_s_two_corner_posts_are_baked_on_the_barn_s_other_sides(self):
        west, _east, south = self.line()
        posts = {(piece["edge"], round(piece["x"] - west)) for piece in self.pieces if piece["role"] == "kit_post" and abs(piece["y"] - south) < 0.1}
        self.assertEqual(posts, {(self.WEST, 0), (self.REST, 16)})

    def test_the_barn_s_own_wall_stands_clear_and_closes_past_the_farmhouse(self):
        body, half = whole_plan.Body(*self.plan["body"]), self.plan["size"][1] * CELL_EDGE
        self.assertLess(body.line("south") + whole_plan.STANDS_OUT, half)
        self.assertEqual(holes(self.plan, self.plan["placements"] + self.plan["miniature_ground"], "south"), set())

    def test_the_only_way_out_is_the_west_one(self):
        sides = [row for row in way_records.read_sides(way_records.path_in(laid_town.WORLD)).values() if any(str(face.get("room")) == self.BARN for face in row["faces"].values())]
        self.assertEqual({face["dir"] for row in sides for face in row["faces"].values() if str(face.get("room")) == self.BARN and face.get("exit", True)}, {"west"})


class WholeHouses(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rows = whole_houses.stored()
        cls.plans = {row["rooms"][0]: whole_houses.plan_of(row) for row in cls.rows}
        cls.outsides = whole_houses.outsides()
        cls.site = whole_houses.from_bake()
        cls.shared = cls.site.shared
        cls.sides = list(way_records.read_sides(way_records.path_in(laid_town.WORLD)).values())
        cls.world = house_drawers.Baked(str(laid_town.WORLD.parents[1]))
        cls.frames = cls.world.plain_frames
        readings = "data/overlays/readings.json"
        cls.stated = json.loads((ROOT / readings).read_text(encoding="utf-8"))["rooms"]
        cls.baked_readings = json.loads((laid_town.WORLD / "manifest.json").read_text(encoding="utf-8"))["inputs"].get(readings, "")
        cls.current_readings = manifest.file_sha(ROOT / readings)

    def test_the_stored_houses_are_what_the_baked_world_and_the_words_ask_for(self):
        self.assertEqual(whole_houses.stale(self.site.files()), [], "python3 -m tools.house_lab.whole_houses")

    def test_houses_that_meet_at_a_corner_keep_out_of_each_other(self):
        edges = laid_town.baked("edges.json.gz")
        kit = {plot["rooms"][0]: plot["design"] for plot in edges["plots"] if len(plot["rooms"]) == 1 and plot["rooms"][0] not in self.plans}
        whole = kits = 0
        for frame in self.site.frames.values():
            own = [room for room in frame["rooms"] if room in self.plans]
            beside = [room for room in frame["rooms"] if room in kit]
            for one, other in [*itertools.combinations(own, 2), *itertools.product(own, beside)]:
                a, b = frame["rooms"][one], frame["rooms"][other]
                apart = [(b[at] + b[at + 2] / 2 - a[at] - a[at + 2] / 2) for at in (0, 1)]
                if a[4] != b[4] or any(abs(abs(gap) - (a[at + 2] + b[at + 2]) / 2) > 0.01 for at, gap in enumerate(apart)):
                    continue
                whole, kits = whole + (other in self.plans), kits + (other in kit)
                east, south = apart[0] * CELL_UNITS, -apart[1] * CELL_UNITS
                drawn = self.plans.get(other) or json.loads((PLOTS / (kit[other] + ".json")).read_text())
                near, far = drawn_boxes(self.plans[one]), drawn_boxes(drawn)
                far = [(key, (box[0] + east, box[1], box[2] + south, box[3] + east, box[4], box[5] + south)) for key, box in far]
                with self.subTest(houses=(one, other)):
                    self.assertEqual([(key, met) for key, box in near for met, held in far
                                      if min(min(box[at + 3], held[at + 3]) - max(box[at], held[at]) for at in range(3)) > CENTIMETRE], [])
        self.assertGreater(min(whole, kits), 0)

    def quoted(self, room: str, words: str) -> bool:
        return whole_record.quoted(words, self.world.rooms[room]["text"])

    def test_every_value_has_a_reason_of_its_own(self):
        for room, form in whole_plan.forms().items():
            for name, choice in form.items():
                if name in ("key", "not_shown"):
                    continue
                with self.subTest(room=room, choice=name):
                    self.assertIn("is", choice)
                    where = choice.get("elsewhere", {"room": room, "words": choice.get("words")})
                    self.assertTrue(where["words"] or choice.get("ours") or choice.get("drawn"))
                    if not where["words"]:
                        continue
                    self.assertTrue(self.quoted(where["room"], where["words"]))
                    says = SAYS.get(name, {})
                    says = says if isinstance(says, str) else says.get(choice["is"], choice["is"] if name == "kind" else None) if isinstance(choice["is"], str) else None
                    if says:
                        self.assertRegex(where["words"].replace("farm house", "farmhouse"), says)

    def test_a_form_s_own_count_of_windows_is_the_count_its_words_state(self):
        for room, form in whole_plan.forms().items():
            if "windows" not in form:
                continue
            with self.subTest(room=room):
                where = form["windows"].get("elsewhere", {"room": room, "words": form["windows"].get("words")})
                words = where["words"]
                if words is None:
                    self.assertTrue(form["windows"].get("ours"))
                    continue
                self.assertTrue(self.quoted(where["room"], words))
                said = WINDOWS_COUNTED.search(words)
                self.assertIsNotNone(said, words)
                self.assertEqual(sum(asked.count for asked in whole_record.windows_asked(form).values()), COUNT_OF[said[1]])

    def test_the_hunters_cabin_has_the_two_windows_its_trail_tells_of(self):
        self.assertTrue(self.quoted("125", "two small windows and a sturdy oakdoor"))
        drawn = next(plan for plan in whole_houses.outsides().values() if plan["rooms"] == ["126"])
        land = [row["key"] for row in drawn["placements"] if row["part"] == "blind_glass"]
        room = [row["key"] for row in self.plans["126"]["placements"] + self.plans["126"]["miniature_ground"] if row["part"] == "blind_glass"]
        self.assertEqual([len(land), len(room)], [2, 2])
        self.assertTrue(all(key.startswith("126/east/") for key in land) and all(key.startswith("east/") for key in room))

    def test_a_broad_window_is_the_widest_and_a_tiny_one_the_smallest(self):
        for plain in (whole_plan.INSIDE_WINDOW, whole_plan.OUTSIDE_WINDOW):
            tiny, narrow, broad = (whole_plan.shaped(plain, shape) for shape in ("tiny", "narrow", "broad"))
            self.assertTrue(tiny.wide < narrow.wide < plain.wide < broad.wide)
            self.assertTrue(tiny.head < plain.head == broad.head == narrow.head)
            self.assertTrue(tiny.span < plain.span == narrow.span < broad.span)
            self.assertEqual({tiny.foot, narrow.foot, broad.foot}, {plain.foot})

    def test_a_puddle_lies_flat_on_the_floor_clear_of_the_walls_and_the_ways(self):
        within = [4.0, 4.0, 4.0, 4.0]
        way = whole_plan.Way("north", 2.0, 1.1, 2.1, (), False, False)
        rows = floor_water.lying({"at": [2.3, -2.3], "wide": 1.9}, within, [])
        for row in rows:
            low, high = checks.extents(row)[1], checks.extents(row)[4]
            self.assertGreaterEqual(low, -0.05)
            self.assertLess(high, 0.03)
        self.assertNotIn("glass", {row["material"] for row in rows})
        for said, ways in (({"at": [3.5, -2.3], "wide": 1.9}, []), ({"at": [2.3, -2.3], "wide": 1.9}, [way])):
            with self.assertRaises(whole_plan.NoPlan):
                floor_water.lying(said, within, ways)

    def test_the_tiny_shack_at_its_old_floor_is_refused(self):
        site, room = self.site, "14358"
        with self.assertRaisesRegex(whole_houses.NoHouse, "below the least|exhausted"):
            site.size_of(room, {**whole_plan.forms()[room], "body": {"is": whole_size.square(4.6)._asdict(), "words": "this tiny shack"}})

    def test_what_a_form_leaves_out_is_said_with_its_reason(self):
        for room, form in whole_plan.forms().items():
            for left in form["not_shown"]:
                with self.subTest(room=room, words=left["words"]):
                    self.assertTrue(self.quoted(room, left["words"]))
                    self.assertTrue(left["why"])
        for name, made in whole_plan.words()["rules"].items():
            with self.subTest(rule=name):
                self.assertTrue(made["is"] and made["ours"])

    def roof_to_come(self, room: str) -> bool:
        said = self.stated.get(whole_plan.forms()[room]["key"], {}).get("sky")
        return roof_pending(said, self.world.rooms[room]["sky"], self.baked_readings, self.current_readings)

    def test_a_house_fills_one_roofed_room_and_nothing_else_draws_it(self):
        layout = whole_houses.room_rects(laid_town.WORLD)
        others = [self.world.bree, self.world.fornost, self.world.room_crowns, self.world.towers]
        baked = {room for plot in laid_town.baked("edges.json.gz")["plots"] for room in plot["rooms"]} - set(self.shared)
        head, _ = place_walls_census.read_pieces(str(laid_town.WORLD / "side_pieces.bin"))
        under_model = {room for listed in head["inside_only"].values() for room in listed}
        beside_model = {face for edge in head["inside_only"] for face in faces_of(str(edge))}
        for row in self.rows:
            room = row["rooms"][0]
            with self.subTest(room=room):
                rect = self.frames[row["frame"]]["rooms"][room]
                size = layout["sizes"].get(room, (1.0, 1.0))
                self.assertEqual([edge_frames.laid(value) for value in size], self.plans[room]["size"])
                centre = layout["centres"].get(room, (rect[0] + rect[2] / 2, rect[1] + rect[3] / 2))
                placed = Layout({room: {"centre": centre, "size": size}})
                self.assertEqual(rect[:4], edge_frames.laid_rect(*geometry.piece_rect(placed, room)))
                self.assertFalse(any(room in table for table in others) or room in baked)
                self.assertNotIn(room, under_model)
                for side in (side for other, side in beside_model if other == room):
                    self.assertIn(side, self.shared[room].sides, "a wall of a building model stands on this side: the row says how the house meets it")
                if self.roof_to_come(room):
                    self.skipTest(f"{room}: the hand layer roofs it, the world was baked before (NEEDS BAKE)")
                self.assertEqual((rect[6], rect[7], rect[8]), (drawn_at(self.plans[room]), "kkkk", "roofed"))

    def test_the_game_takes_every_whole_plan(self):
        lids = {room: cluster for cluster in self.world.clusters.values() for room in cluster["rooms"]}
        self.assertEqual(len({room for row in self.rows for room in row["rooms"]}), sum(len(row["rooms"]) for row in self.rows))
        for row in self.rows:
            room = row["rooms"][0]
            plan = self.plans[room]
            with self.subTest(room=room):
                self.assertEqual((len(row["rooms"]), plan["offsets"]), (1, [[0, 0]]))
                self.assertTrue(plan["finish"])
                self.assertGreater(plan["wall_top"], 0)
                self.assertEqual(self.world.frame_of[room], row["frame"])
                if self.roof_to_come(room):
                    self.skipTest(f"{room}: the hand layer roofs it, the world was baked before (NEEDS BAKE)")
                self.assertEqual(self.world.rooms[room]["sky"], "roofed")
                under = set(map(str, lids[room]["rooms"]))
                self.assertIn(room, under)
                if under != {room}:
                    self.assertTrue(under <= set(self.shared), "one lid over several houses: each of them has a shared row")
                    self.assertFalse(any(lids[room].get("capped", ())) or lids[room]["roof"].get("house"), "the game parts only a plain lid between its houses")
                self.assertFalse(lids[room]["roof"].get("unwalled"))

    def test_each_wall_is_closed_but_for_the_doorways_first_seen(self):
        for room, plan in self.plans.items():
            shown, _ = whole_houses.ways_of(self.sides, room, cells(plan))
            for side in SIDES:
                with self.subTest(room=room, side=side):
                    way = next((way for way in shown if way.side == side), None)
                    split = split_open(room, plan, side)
                    open_at = holes(plan, side_rows(plan, side) + [row for row in plan["miniature_ground"] if row["key"].startswith("post/")], side) - split
                    if way is None:
                        self.assertEqual(open_at, set())
                        self.assertEqual(plan["frames"][whole_plan.ROOM][side]["way"], [])
                        continue
                    drawn = drawn_way(plan, way)
                    self.assertEqual({point for point in open_at if not in_doorway(point, drawn)}, set())
                    self.assertGreater(len(open_at) * STEP * STEP, 0.8 * drawn.width * drawn.height)
                    stored = plan["frames"][whole_plan.ROOM][side]["way"]
                    self.assertTrue(all(abs(a - b) <= CENTIMETRE for a, b in zip(stored, way.window, strict=True)))

    def test_a_doorway_found_later_opens_only_in_its_own_part(self):
        for room, plan in self.plans.items():
            _, kept = whole_houses.ways_of(self.sides, room, cells(plan))
            with self.subTest(room=room):
                self.assertEqual({part["side"] for part in plan.get("doors", ())}, {way.side for way in kept})
            for way in kept:
                part = next(part for part in plan["doors"] if part["side"] == way.side)
                corners = [row for row in plan["miniature_ground"] if row["key"].startswith("post/")]
                with self.subTest(room=room, side=way.side):
                    opened = holes(plan, part["ground"] + corners, way.side)
                    self.assertGreater(len(opened) * STEP * STEP, 0.8 * way.width * way.height)
                    self.assertTrue(all(in_doorway(point, way) for point in opened))

    def test_the_corners_of_a_house_on_the_land_have_the_colour_of_its_walls(self):
        for name, drawn in whole_houses.outsides().items():
            for room in {row["key"].split("/")[0] for row in drawn["placements"] if "/fill-" in row["key"]}:
                wall = whole_plan.group(whole_plan.forms()[room], "wall")
                worn = {(row["material"], row.get("colour")) for row in drawn["placements"] if row["key"].startswith(f"{room}/") and "/fill-" in row["key"]}
                with self.subTest(house=name, room=room):
                    self.assertEqual(worn, {(whole_plan.board_of(wall["material"]), wall["colour"])})

    def test_foundation_endpoints_stay_on_the_plot_and_the_doors_keep_their_halls(self):
        sites = outer_crowns.kit_plans(str(ROOT))
        for space, drawn in self.outsides.items():
            site = sites[space]
            front, look = site["door_side"], homes.Look.from_saved(site["look"])
            wide, deep = look.length, look.depth
            if (look.front == "long") != (front in ("north", "south")):
                wide, deep = deep, wide
            rows = drawn["placements"]
            feet = boxes(rows, {"plinth"})
            with self.subTest(space=space):
                for axis, length in ((0, wide), (2, deep)):
                    end = length / 2 + whole_plan.PLINTH_OUT
                    self.assertAlmostEqual(min(b[axis] for b in feet), -end, places=3)
                    self.assertAlmostEqual(max(b[axis + 3] for b in feet), end, places=3)
                for way in whole_plan.seen_doors(look, front):
                    along = 0 if way.side in ("north", "south") else 2
                    sill, = [r for r in rows if r["key"].endswith(f"/{way.side}/threshold")]
                    self.assertAlmostEqual(sill["origin"][along], way.at, places=3)
                    self.assertAlmostEqual(sill["size"][0], way.width + whole_plan.JAMBS, places=3)
                    prefix = f"{drawn['rooms'][0]}/{way.side}/door/"
                    bay = {r["key"].removeprefix(prefix): r for r in rows if r["key"].startswith(prefix)}
                    if bay or drawn["rooms"][0] == "120206":
                        self.check_compact_door(bay, rows, way, along, (wide if along else deep) / 2)

    def check_compact_door(self, bay, rows, way, along, face):
        lintel = bay["lintel"]
        self.assertAlmostEqual(lintel["size"][0], way.width)
        self.assertAlmostEqual(lintel["origin"][1] - lintel["size"][1] / 2, way.height)
        ends = [checks.extents(bay["jamb-" + hand]) for hand in ("left", "right")]
        ends.sort(key=lambda box: box[along])
        self.assertAlmostEqual(ends[0][along + 3], way.at - way.width / 2)
        self.assertAlmostEqual(ends[1][along], way.at + way.width / 2)
        for row in rows:
            if row["shape"] != "box" and row["part"] != "vale_log":
                continue
            if row["part"] in ("door_leaf", "strap") or "/hall/" in row["key"]:
                continue
            bounds = checks.extents(row)
            near, far = sorted(bounds[axis] * SIDES[way.side][1] for axis in (2 - along, 5 - along))
            if far <= face - whole_plan.WALL or near > face + 0.1 or bounds[4] <= 0.05 or bounds[1] >= way.height - 0.001:
                continue
            self.assertTrue(bounds[along] >= way.at + way.width / 2 - 0.001 or bounds[along + 3] <= way.at - way.width / 2 + 0.001, row["key"])

    def test_the_path_sees_both_windows_and_the_ruined_cottage_keeps_its_hinges(self):
        hut = self.outsides["space:house-11331"]["placements"]
        self.assertEqual(len([r for r in hut if r["part"] == "blind_glass" and r["key"].startswith("11331/south/")]), 2)
        cottage = self.outsides["space:house-10960"]["placements"]
        self.assertEqual(len([r for r in cottage if "/hinge/" in r["key"]]), 2)
        self.assertFalse(any(r["part"] == "door_leaf" for r in cottage))

    def test_the_five_small_dwellings_fit_the_counted_chairs_and_ways(self):
        site = self.site
        for room in ("113702", "113072", "10960", "18769", "11394"):
            with self.subTest(room=room):
                plan, fit = self.plans[room], site.sized[room]
                self.assertTrue(plan["small"])
                self.assertLess(fit.side, whole_plan.CELL - 2 * whole_plan.WALL)
                self.assertEqual(plan["body"], list(fit.body))
                ways, kept, things, furniture, solids = site.demands(room, whole_plan.forms()[room])
                if room in ("18769", "11394"):
                    self.assertEqual(sum(t.name == "chair" for t in things), 4 if room == "18769" else 6)
                self.assertFalse(whole_size.fault(whole_plan.forms()[room], fit.body, ways, kept, things, furniture, solids))

    def test_the_stone_foot_runs_unbroken_from_corner_to_corner(self):
        for drawn, sides in foot_sides(self.site, self.plans, self.outsides):
            rows = drawn.get("miniature_ground") or drawn["placements"]
            feet = [box for box in boxes(rows, {"plinth"}) if box[1] < -drawn_at(drawn)]
            for side in sides:
                at, sign = SIDES[side]
                line = max(max(box[2 - at * 2] * sign, box[5 - at * 2] * sign) for box in feet)
                spans = sorted((box[at * 2], box[at * 2 + 3]) for box in feet if max(box[2 - at * 2] * sign, box[5 - at * 2] * sign) > line - 0.1)
                walls = [box for box in boxes(rows, {"post_outside"})]
                low, high = min(box[at * 2] for box in walls), max(box[at * 2 + 3] for box in walls)
                with self.subTest(house=drawn["key"], side=side):
                    reached = low + JOINT
                    for start, end in spans:
                        self.assertLessEqual(start, reached + JOINT)
                        reached = max(reached, end)
                    self.assertGreaterEqual(reached, high - JOINT)

    def test_four_corner_posts_stand_at_the_ends_of_the_walls(self):
        for room, plan in self.plans.items():
            posts = {tuple(round(float(v) * drawn_at(plan), 1) for v in row["key"].split("/")[2].split(",")) for row in plan["miniature_ground"] if row["key"].startswith("post/")}
            with self.subTest(room=room):
                wide, deep = whole_plan.Body(*plan["body"]).size
                self.assertEqual(posts, {(x, z) for x in (0.0, round(wide, 1)) for z in (0.0, round(deep, 1))})

    def test_no_eave_hangs_before_a_doorway_or_its_casing(self):
        for name, drawn in self.outsides.items():
            with self.subTest(house=name):
                self.assertTrue(door_view.doorways(drawn["placements"]))
                self.assertEqual(door_view.lack(drawn["placements"]), 0.0)

    def test_every_wall_meets_the_roof(self):
        for room, plan in self.plans.items():
            roof = [dict(row, local={"origin": row["origin"]}) for row in plan["placements"] if row["part"] in ROOFING and row["shape"] == "hull"]
            high_walls = boxes(plan["placements"], {"mono_wall"})
            for side, (across, sign) in SIDES.items():
                low, high = whole_plan.Body(*plan["body"]).reach(side)
                gaps = []
                for step in range(int((high - low) / 0.5) - 1):
                    along, over = low + 0.513 + step * 0.5, sign * (reach(plan, side) - 0.007)
                    point = (along, over) if across == 0 else (over, along)
                    cuts = [cut for piece in roof if (cut := checks.hull_section(piece, *point))]
                    cuts += [(box[1], box[4]) for box in high_walls if box[0] <= point[0] <= box[3] and box[2] <= point[1] <= box[5]]
                    if not cuts or min(cut[0] for cut in cuts) > plan["wall_top"] + 0.05 or max(cut[1] for cut in cuts) <= plan["wall_top"]:
                        gaps.append(point)
                with self.subTest(room=room, side=side):
                    self.assertEqual(gaps, [])

    def test_a_chimney_stands_only_over_a_hearth_the_room_has(self):
        for room, plan in self.plans.items():
            stacks = [row for row in plan["placements"] if row["part"] == "chimney"]
            text = self.world.rooms[room]["text"]
            with self.subTest(room=room):
                self.assertEqual(len(stacks), int("hearth" in plan))
                form = whole_plan.forms()[room]
                if re.search(r"fireplace|hearth|chimney", text):
                    self.assertTrue("hearth" in form or any(re.search(r"fireplace|hearth", said["words"]) for said in form["not_shown"]))
                if stacks:
                    self.assertTrue(form["hearth"].get("words") or form["hearth"].get("drawn"))
                    x, z = plan["hearth"]["at"]
                    self.assertLess(max(abs(stacks[0]["origin"][0] - x), abs(stacks[0]["origin"][2] - z)), 0.9)

    def test_the_pipe_of_a_stove_at_the_hearth_rises_inside_the_stack(self):
        looked = 0
        for room, plan in self.plans.items():
            if "hearth" not in plan or "stove_depth" in plan["hearth"]:
                continue
            stack = checks.extents(next(row for row in plan["placements"] if row["part"] == "chimney"))
            lies, sign = SIDES[plan["hearth"]["side"]]
            at = 0 if lies else 2
            fire = (plan["hearth"]["at"][0], 0.0, plan["hearth"]["at"][1])
            out = sorted(sign * (stack[end] - fire[at]) for end in (at, at + 3))
            across = [stack[2 - at] - fire[2 - at], stack[5 - at] - fire[2 - at]]
            looked += 1
            with self.subTest(room=room):
                self.assertLessEqual(out[0], PIPE_BEHIND - PIPE_THICK)
                self.assertGreaterEqual(out[1], PIPE_BEHIND + PIPE_THICK)
                self.assertLessEqual(across[0], -PIPE_ASIDE - PIPE_THICK)
                self.assertGreaterEqual(across[1], PIPE_ASIDE + PIPE_THICK)
        self.assertGreater(looked, 0)

    def test_a_carved_piece_is_drawn_by_its_points(self):
        for room, plan in self.plans.items():
            for row in plan["placements"] + plan["miniature_ground"]:
                if "points" in row:
                    self.assertIn(row["shape"], ("hull", "profile"), f"{room}: {row['key']}")

    def test_no_window_stands_behind_the_hearth_or_the_shelves(self):
        for room, plan in self.plans.items():
            for side in filter(None, (plan.get("hearth", {}).get("side"), plan.get("shelves"))):
                with self.subTest(room=room, side=side):
                    self.assertFalse([row for row in side_rows(plan, side) if row["part"] == "blind_glass"])

    def test_windows_follow_one_rule_and_know_nothing_of_the_ways(self):
        for room, plan in self.plans.items():
            form = whole_plan.forms()[room]
            asked = whole_plan.rule("windows")
            held = {plan.get("hearth", {}).get("side"), plan.get("shelves")}
            shared = {side for side in SIDES if reach(plan, side) == CELL_EDGE}
            shown, _ = whole_houses.ways_of(self.sides, room, cells(plan))
            seen: dict[int, list] = {}
            for side in SIDES:
                rows = side_rows(plan, side)
                eaves = SIDES[side][0] == (0 if plan_ridge(form, room, self.sides) == "x" else 1)
                usual = asked["under the eaves" if eaves else "gable end"] if form["kind"]["is"] in asked["kinds"] else 0
                usual = min(usual, form.get("window_limits", {}).get("is", {}).get(side, usual))
                count = 0 if side in held | shared else whole_record.windows_asked(form).get(side, whole_record.Asked(0, "")).count if "windows" in form else usual
                with self.subTest(room=room, side=side):
                    self.assertEqual(len(windows_of(rows, side)), count)
                    if not any(way.side == side for way in shown) and count:
                        seen.setdefault(count, []).append([along for along, _ in windows_of(rows, side)])
            with self.subTest(room=room):
                for alike in seen.values():
                    self.assertTrue(all(max(abs(a - b) for a, b in zip(sorted(map(abs, one)), sorted(map(abs, alike[0])), strict=True)) < 0.05 for one in alike))

    def test_every_small_house_keeps_the_middle_of_its_walls_clear_of_windows(self):
        glass = whole_plan.INSIDE_WINDOW
        off = round((whole_plan.DOOR_SPANS[1] + glass.span) / 2 + whole_plan.APART, 2)
        seen = 0
        for room, plan in self.plans.items():
            if not plan.get("small"):
                continue
            for side in SIDES:
                found = [along for along, _ in windows_of(side_rows(plan, side), side)]
                seen += bool(found)
                with self.subTest(room=room, side=side):
                    if found and whole_plan.shape_of(whole_plan.forms()[room], side) == "broad":
                        wide = whole_plan.shaped(glass, "broad").span
                        self.assertGreaterEqual(min(map(abs, found)) - wide / 2, whole_plan.DOOR_SPANS[0] / 2 + whole_plan.APART)
                        continue
                    self.assertIn(found, ([], [off], [-off, off]))
        self.assertGreater(seen, 1)

    def test_a_way_found_leaves_the_windows_of_its_wall_where_they_were(self):
        for room, plan in self.plans.items():
            for part in plan.get("doors", ()):
                with self.subTest(room=room, side=part["side"]):
                    self.assertEqual(windows_of(part["ground"], part["side"]), windows_of(side_rows(plan, part["side"]), part["side"]))

    def test_no_plan_draws_a_leaf_of_its_own(self):
        for room, plan in self.plans.items():
            rows = plan["placements"] + plan["miniature_ground"] + [row for part in plan.get("doors", ()) for row in part["ground"]]
            with self.subTest(room=room):
                self.assertEqual([row["key"] for row in rows if LEAF.search(row["key"]) or row["part"] == "door_leaf"], [])
        for space, drawn in self.outsides.items():
            with self.subTest(space=space):
                self.assertLessEqual(sum(row["part"] == "door_leaf" for row in drawn["placements"]), 1)
                self.assertEqual([row["key"] for row in drawn["placements"] if row["part"] != "door_leaf" and LEAF.search(row["key"])], [])

    def test_no_log_wall_shows_a_pier_of_bare_board(self):
        piers = 0
        for room, plan in self.plans.items():
            rows = plan["miniature_ground"] + [row for part in plan.get("doors", ()) for row in part["ground"]]
            logged = {row["key"].rsplit("/", 1)[0] for row in rows if row["part"] == "vale_log"}
            if not logged or not plan.get("small") or "trunks" in whole_plan.forms()[room]:
                continue
            found = [row for row in rows if row["part"] != "vale_log" and ((row["part"] == "plain_end" and row["role"] == "interior") or "/reveal-" in row["key"]) and row["size"][0] >= whole_plan.UPRIGHT_FROM and not row["key"].startswith("post/")]
            piers += sum(row["size"][0] < 0.6 for row in found)
            with self.subTest(room=room):
                self.assertEqual([row["key"] for row in found if row["key"] not in logged], [])
        self.assertGreater(piers, 0)

    def test_the_floor_ends_at_the_inner_face_of_every_wall(self):
        for room, plan in self.plans.items():
            for side, line in zip(whole_plan.Body._fields, plan["inside"], strict=True):
                across, sign = SIDES[side]
                at = 2 if across == 0 else 0
                inner = [min(box[at] * sign, box[at + 3] * sign) for box in boxes([row for row in side_rows(plan, side) if not in_next_wall(plan, row, side)], CLOSING - {"sill_beam", "plinth", "post"}) if on_side(box, side, reach(plan, side))]
                with self.subTest(room=room, side=side):
                    self.assertGreaterEqual(min(inner), line - 0.25)
                    self.assertLess(line, reach(plan, side))
                    self.assertGreaterEqual(line, 1.9)

    def test_the_land_shows_the_same_house_as_the_inside(self):
        for row in self.rows:
            room = row["rooms"][0]
            if room in self.shared:
                continue
            with self.subTest(room=room):
                inside, outside = whole_houses.looks_of(room, self.plans[room], self.outsides[row["frame"]])
                self.assertEqual(inside, outside)

    def test_a_difference_between_land_and_inside_is_refused(self):
        row = self.rows[0]
        drawn = json.loads(json.dumps(self.outsides[row["frame"]]))
        drawn["placements"] = [piece for piece in drawn["placements"] if piece["part"] != "blind_glass"]
        with self.assertRaisesRegex(whole_houses.NoHouse, "windows"):
            whole_houses.same_house(row["rooms"][0], self.plans[row["rooms"][0]], drawn)

    def test_a_ridge_that_turns_between_land_and_inside_is_refused(self):
        row = self.rows[0]
        room, space = row["rooms"][0], row["frame"]
        site = self.site
        shown, kept = site.ways(room)
        turned = "west" if (shown or kept)[0].side in ("north", "south") else "north"
        along = mock.patch.dict(whole_plan.forms()[room], {"ridge": {"is": "along the door"}})
        home = mock.patch.object(outer_crowns, "kit_plans", return_value={space: {"door_side": turned}})
        with along, home, self.assertRaisesRegex(whole_houses.NoHouse, "ridge"):
            site.same_ridge(room, space)

    def test_the_way_and_the_leaf_stay_those_of_the_home_the_bake_read(self):
        homes = outer_crowns.kit_plans(str(ROOT))
        self.assertEqual(set(self.outsides), {row["frame"] for row in self.rows if row["rooms"][0] not in self.shared})
        for space, drawn in self.outsides.items():
            with self.subTest(space=space):
                self.assertEqual(set(drawn) - {"shut"}, {"schema", "rooms", "key", "old", "placements"})
                shown, held = ([{name: value for name, value in row.items() if name != "fittings"} for row in plan["placements"] if row["part"] == "door_leaf"] for plan in (drawn, homes[space]))
                self.assertEqual(shown, held)

    def test_a_side_in_its_shut_state_is_one_whole_wall(self):
        switched = 0
        for space, drawn in self.outsides.items():
            doorways = {tuple(row["key"].split("/")[:2]) for row in drawn["placements"] if row["key"].endswith("/threshold")}
            kept = {(room, way.side) for room in drawn["rooms"] for way in self.site.ways(room)[1]}
            shut = drawn.get("shut", [])
            with self.subTest(space=space):
                self.assertEqual([tuple(row["way"]) for row in shut if "way" in row], sorted(doorways & kept))
            for room, side in sorted(doorways & kept):
                switched += 1
                head = f"{room}/{side}/"
                turn = next(row["yaw"] for row in drawn["placements"] if row["key"].startswith(head))
                hung = {row["key"] for row in drawn["placements"] if row["part"] in ("home_dark", "door_leaf") and row["yaw"] == turn}
                with self.subTest(space=space):
                    self.assertTrue(all(row["key"].startswith(head) for row in shut))
                    self.assertEqual({key for row in shut for key in row.get("drops", [])}, hung)
                    self.assertEqual([row["key"] for row in shut if row["part"] == "plinth"], [f"{head}shut"])
                    self.assertFalse({row["part"] for row in shut} & {"door", "gate", "door_leaf", "home_dark"})
                    self.assertFalse([row["key"] for row in shut if row["key"].endswith("/threshold")])
                    self.assertEqual([row["size"] for row in shut if row["part"] == "blind_glass"], [row["size"] for row in drawn["placements"] if row["part"] == "blind_glass" and row["key"].startswith(head)])
        self.assertGreater(switched, 0)

    def test_a_house_that_changes_beyond_its_shut_side_is_refused(self):
        foot = {"key": "a/north/foot-0/plinth", "part": "plinth", "yaw": 180.0}
        roof = {"key": "a/roof", "part": "roof_plane", "yaw": 0.0}
        self.assertEqual([row["key"] for row in whole_plan.shut_side("a", "north", [foot, roof], [foot, roof], [])], ["a/north/shut"])
        with self.assertRaisesRegex(whole_plan.NoPlan, "more than the north side"):
            whole_plan.shut_side("a", "north", [foot, roof], [foot], [])

    def test_the_kinds_are_told_apart_by_form(self):
        forms = whole_plan.forms()
        looks = {}
        for form in forms.values():
            looks.setdefault(form["kind"]["is"], set()).add((whole_plan.choice(form, "roof_form"), whole_plan.choice(form, "door"), whole_plan.small(form), CELL_EDGE in whole_plan.choice(form, "body", {}).values()))
        for kind in ("shed", "shack", "stable", "barn", "farmhouse"):
            others = set().union(*(looks[other] for other in looks if other != kind))
            with self.subTest(kind=kind):
                self.assertFalse(looks[kind] & others - (looks["cottage"] | looks["cabin"] if kind == "farmhouse" else set()))

    def test_the_house_is_made_of_the_kit_s_textured_materials(self):
        materials = json.loads((ROOT / "data" / "house_kit" / "materials.json").read_text(encoding="utf-8"))["materials"]
        textured = {name for name, row in materials.items() if "layer" in row or "picture" in row}
        for name, rows in [(room, plan["placements"] + plan["miniature_ground"]) for room, plan in self.plans.items()] + [(space, row["placements"]) for space, row in self.outsides.items()]:
            with self.subTest(name=name):
                self.assertEqual({row["material"] for row in rows if "material" in row and row["part"] not in ("sign_emblem", "flashing", "drape")} - textured - {GLASS}, set())


if __name__ == "__main__":
    unittest.main()
