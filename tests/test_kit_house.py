import json
import math
import os
import sys
import unittest
from typing import ClassVar
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.layout_py import map_buildings  # noqa: E402
from bake.planes import building_size  # noqa: E402
from bake.props import word_rules  # noqa: E402
from bake.room_rules import model_doors  # noqa: E402
from bake.room_rules.room_facts import sky as room_sky  # noqa: E402
from bake.room_rules.side_records import door_models, kit_house  # noqa: E402
from tests.test_edges_doors import way, world  # noqa: E402
from tests.test_edges_houses import town  # noqa: E402
from tools.house_lab import door_view, plain_houses  # noqa: E402

COMPASS = {"west": (-1, 0), "north": (0, -1), "east": (1, 0), "south": (0, 1)}
FACES = {"front": (0, 1), "back": (0, -1), "right": (1, 0), "left": (-1, 0)}
STORED = sorted(name.removesuffix(".json") for name in os.listdir(os.path.join(ROOT, "data", "house_kit", "plain")))


def turned(face, front):
    angle = math.atan2(*COMPASS[front])
    x, z = FACES[face]
    return round(x * math.cos(angle) + z * math.sin(angle)), round(-x * math.sin(angle) + z * math.cos(angle))


class Designs(unittest.TestCase):
    def test_the_face_a_side_meets_is_the_one_the_turned_model_shows_there(self):
        for front in COMPASS:
            for side in COMPASS:
                self.assertEqual(turned(model_doors.model_face(front, side), front), COMPASS[side], (front, side))

    def test_a_design_is_its_name(self):
        for name in STORED:
            self.assertEqual(kit_house.Design.read(name).name, name)

    def test_a_windowless_cell_keeps_its_door_and_no_windows(self):
        plain = kit_house.Design("hut", "plank", "kept", {(0, 0): ("front",)})
        blind = kit_house.Design("hut", "plank", "kept", {(0, 0): ("front",)}, blind=frozenset({(0, 0)}))
        self.assertEqual(kit_house.Design.read(blind.name), blind)
        self.assertTrue(any(o.kind == "window" for o in plain_houses.fixture_of(plain).openings))
        self.assertEqual([(o.side, o.kind) for o in plain_houses.fixture_of(blind).openings], [("south", "door")])

    def test_every_word_of_the_kinds_names_something_that_is_there(self):
        table = kit_house.kinds()
        self.assertLessEqual(set(table["looks"].values()), set(table["types"]))
        self.assertLessEqual(set(table["read_walls"].values()) | set(table["said_walls"].values()) | set(table["own_walls"].values()), set(table["walls"]))
        self.assertLessEqual(set(table["said_kinds"]) | {kind for kinds in table["peoples"].values() for kind in kinds.values()}, set(table["types"]))
        self.assertEqual(set(table["own_walls"]), set(table["types"]))

    def test_a_stored_design_is_what_its_name_builds_and_the_door_table_says_the_same(self):
        for name in STORED:
            with self.subTest(name=name), open(os.path.join(ROOT, "data", "house_kit", "plain", name + ".json"), encoding="utf-8") as handle:
                kept = json.load(handle)
                self.assertEqual(kept, json.loads(json.dumps(plain_houses.built(name))))
                self.assertEqual(model_doors.standing_house(kit_house.FOLDER + name + ".json"), {k: kept[k] for k in ("size", "faces", "doorways")})
                self.assertEqual(building_size.model_size(kit_house.FOLDER + name + ".json"), tuple(kept["size"]))

    def test_no_eave_hangs_before_a_doorway_or_its_casing(self):
        for name in STORED:
            design = kit_house.Design.read(name)
            middle = tuple(float(side) / 2 for side in plain_houses.fixture_of(design).size)
            leaves = plain_houses.built_from(design, middle, plain_houses.AS_MADE).leaves
            with self.subTest(name=name), open(os.path.join(ROOT, "data", "house_kit", "plain", name + ".json"), encoding="utf-8") as handle:
                rows = json.load(handle)["placements"]
                doors = plain_houses.doorways(rows, leaves)
                self.assertEqual(len(doors), sum(len(faces) for faces in design.cells.values()))
                self.assertEqual(door_view.lacking(rows, doors), 0.0)

    def test_a_ruin_stands_in_stone_with_a_gable_and_timber_and_closes_round_the_person_inside(self):
        for name in (n for n in STORED if n.startswith("ruin-stone-")):
            with self.subTest(name=name), open(os.path.join(ROOT, "data", "house_kit", "plain", name + ".json"), encoding="utf-8") as handle:
                rows = json.load(handle)["placements"]
                parts = {row["part"] for row in rows}
                self.assertLessEqual({"wall", "log", "rubble", "tuft"}, parts)
                keys = {row["key"].split("/")[0] for row in rows}
                self.assertLessEqual({"cap", "timber", "flag", "heap", "jamb", "sill"}, keys)
                tops = sorted((max(p[1] + r["origin"][1] for p in r["points"]) for r in rows if r["key"].startswith("wall/")), reverse=True)
                self.assertGreater(tops[0] - tops[-1], 1.5)
                self.assertGreater(tops[0], 2.5)
                self.assertGreater(tops[len(tops) // 2], 0.4)
                for side in ("south", "north", "east", "west"):
                    wall = [r for r in rows if r["key"] == "wall/%s/0" % side or r["key"].startswith("wall/%s/" % side)]
                    self.assertTrue(wall, side)

    def test_a_ruin_draws_no_way_that_is_hidden(self):
        for name in (n for n in STORED if n.startswith("ruin-")):
            with self.subTest(name=name), open(os.path.join(ROOT, "data", "house_kit", "plain", name + ".json"), encoding="utf-8") as handle:
                doc = json.load(handle)
                faces = {key.split("/")[1] for key in (r["key"] for r in doc["placements"]) if key.startswith("leaf/")}
                self.assertEqual(faces, {f for f, held in doc["faces"].items() if held["leaves"]})
                self.assertFalse([r for r in doc["placements"] if r["key"].startswith(("trap", "hatch", "stair"))])

    def test_the_general_ruin_has_no_stack_hearth_table_or_mantel_and_only_the_cottage_has_them(self):
        for name in (n for n in STORED if n.startswith("ruin-")):
            with self.subTest(name=name):
                keys = {row["key"].split("/")[0] for row in stored(name)["placements"]}
                own = {"stack", "hearth", "table", "mantel", "breast"}
                if kit_house.Design.read(name).state == "cottage":
                    self.assertLessEqual(own, keys)
                else:
                    self.assertFalse(own & keys)

    def test_the_cottage_is_laid_in_field_stone_and_dressed_only_where_a_mason_would_dress_it(self):
        rows = stored("ruin-stone-cottage-0.0.front")["placements"]
        walls = [row for row in rows if row["key"].startswith(("wall/", "cap/"))]
        self.assertTrue(walls)
        self.assertEqual({row["material"] for row in walls}, {"rubble"})
        dressed = {row["key"].split("/")[0] for row in rows if row.get("material") == "stone"}
        self.assertLessEqual(dressed, {"jamb", "lintel", "quoin", "sill", "head", "reveal", "stack", "shoulder", "breast", "soot"})
        door = next(row for row in rows if row["part"] == "door_leaf")["origin"]
        for row in rows:
            if row["key"].startswith("cap/"):
                at = [sum(p[i] for p in row["points"]) / len(row["points"]) + row["origin"][i] for i in range(3)]
                self.assertGreater(math.hypot(at[0] - door[0], at[2] - door[2]), 1.5)

    def test_the_cottage_table_is_round_and_the_east_window_has_sill_lintel_and_a_broken_frame(self):
        rows = stored("ruin-stone-cottage-0.0.front")["placements"]
        top = next(row for row in rows if row["key"].startswith("table/top"))
        self.assertGreaterEqual(len(top["points"]) // 2, 20)
        east = {row["key"].split("/")[0] for row in rows if row["key"].endswith(tuple("/east/%d" % n for n in range(6))) or "/east/" in row["key"]}
        self.assertLessEqual({"sill", "head", "reveal"}, east)
        self.assertEqual(len([row for row in rows if row["key"].startswith("head/east")]), 2)

    def test_the_cottage_keeps_the_walkers_spot_and_the_way_in_free_of_table_beams_and_the_door_leaf(self):
        rows = stored("ruin-stone-cottage-0.0.front")["placements"]
        leaf = next(row for row in rows if row["part"] == "door_leaf")
        door_x = leaf["origin"][0]
        wide = leaf["size"][0] / 2 + 0.6

        def samples(row):
            ox, oy, oz = row["origin"]
            points = [(x + ox, y + oy, z + oz) for x, y, z in row["points"]]
            half = len(points) // 2
            ends = [tuple(sum(p[i] for p in group) / len(group) for i in range(3)) for group in (points[:half], points[half:])]
            return [tuple(ends[0][i] + (ends[1][i] - ends[0][i]) * k / 12 for i in range(3)) for k in range(13)] + points

        for row in rows:
            if row["key"].startswith(("table/", "timber/")) and row["key"].split("/")[1] != "purlin":
                for x, y, z in samples(row):
                    if row["key"].startswith("table/"):
                        self.assertGreater(math.hypot(x, z), 0.65 if y < 1.0 else 0.0, row["key"])
                    elif y < 2.0:
                        self.assertGreater(math.hypot(x, z), 0.7, row["key"])
                    if y < 2.0 and row["key"].split("/")[0] in ("table", "timber"):
                        inside = leaf["origin"][2] - z
                        self.assertFalse(abs(x - door_x) < wide and 0.0 < inside < 2.8, row["key"])
        table = next(row for row in rows if row["key"].startswith("table/top"))
        self.assertGreater(math.hypot(*[sum(p[i] for p in table["points"]) / len(table["points"]) + table["origin"][i] for i in (0, 2)]), 1.2)

    def test_the_cottage_leaves_a_strip_of_plaster_and_a_roof_timber_in_its_gable(self):
        keys = {row["key"].split("/")[0] + "/" + row["key"].split("/")[1] for row in stored("ruin-stone-cottage-0.0.front")["placements"]}
        self.assertTrue(any(key.startswith("plaster/") for key in keys))
        self.assertIn("timber/purlin", keys)

    def test_the_cottage_has_the_ruined_leaf_of_its_door_and_the_chooser_never_names_a_cottage(self):
        doc = stored("ruin-stone-cottage-0.0.front")
        self.assertEqual(doc["doorways"], ["front"])
        self.assertEqual(doc["faces"]["front"]["leaves"], ["leaf/front/00"])
        self.assertEqual([row.get("role") for row in doc["placements"] if row["part"] == "door_leaf"], ["ruined"])
        for name in STORED:
            if kit_house.Design.read(name).state != "cottage":
                self.assertFalse([row for row in stored(name)["placements"] if row["part"] == "door_leaf" and row.get("role") == "ruined"])
        self.assertIn("cottage", kit_house.STATES)

    def test_a_row_names_its_level_of_detail_and_each_level_holds_fewer_triangles(self):
        for name in (n for n in STORED if n.startswith("ruin-")):
            with self.subTest(name=name):
                rows = stored(name)["placements"]
                self.assertLessEqual({row.get("detail", 2) for row in rows}, {0, 1, 2})
                count = {level: sum(len(row.get("faces", ())) for row in rows if row.get("detail", 2) >= level) for level in (0, 1, 2)}
                self.assertGreater(count[0], count[1])
                self.assertGreater(count[1], count[2])
                self.assertGreater(count[2], 0)

    def test_a_house_has_a_leaf_in_its_outer_wall_on_every_way_that_shuts_and_none_elsewhere(self):
        for name in STORED:
            with self.subTest(name=name):
                rows, design = stored(name)["placements"], kit_house.Design.read(name)
                wide, deep = design.spread()
                want = sorted((face, x, z) for (x, z), faces in design.cells.items() for face in faces if ((x, z), face) not in design.gaps)
                got = []
                for leaf in (row for row in rows if row["part"] == "door_leaf"):
                    nx, nz = FACES[leaf["face"]]
                    rim = max(row["origin"][0] * nx + row["origin"][2] * nz for row in rows if row["part"] in ("plinth", "wall", "board") and row["origin"][1] < leaf["size"][1])
                    if len(design.cells) == wide * deep:
                        self.assertLess(abs(leaf["origin"][0] * nx + leaf["origin"][2] * nz - rim), 0.6)
                    self.assertAlmostEqual(leaf["origin"][1] - leaf["size"][1] / 2, 0.0, delta=0.1)
                    got.append((leaf["face"], min(range(wide), key=lambda x: abs((x - (wide - 1) / 2) * 16 - leaf["origin"][0])),
                                min(range(deep), key=lambda z: abs(-(z - (deep - 1) / 2) * 16 - leaf["origin"][2]))))
                self.assertEqual(sorted(got), want)

    def test_a_door_opens_into_the_house_and_turns_clear_of_its_jambs(self):
        for name in STORED:
            rows = stored(name)["placements"]
            solids = [planes(row) for row in rows if row["part"] in ("plinth", "wall", "log", "door", "gate", "board") and row["shape"] in ("box", "hull")
                      and row["origin"][1] - row["size"][1] / 2 < 2.0]
            for leaf in (row for row in rows if row["part"] == "door_leaf"):
                for turn in (0, 20, 40, 60, 80):
                    for at in swung(leaf, turn):
                        with self.subTest(name=name, leaf=leaf["key"], turn=turn):
                            self.assertFalse([1 for solid in solids if all(sum(n * v for n, v in zip(normal, at, strict=False)) < reach - 0.02 for normal, reach in solid)])
                nx, nz = FACES[leaf["face"]]
                opened = [(at[0] - leaf["origin"][0]) * nx + (at[2] - leaf["origin"][2]) * nz for at in swung(leaf, 80)]
                self.assertLess(min(opened), -0.8, (name, leaf["key"]))


def stored(name):
    with open(os.path.join(ROOT, "data", "house_kit", "plain", name + ".json"), encoding="utf-8") as handle:
        return json.load(handle)


def turn_of(row, at):
    p, y, r = (math.radians(row.get(k, 0.0)) for k in ("pitch", "yaw", "roll"))
    a, b, c = at
    a, b = a * math.cos(r) - b * math.sin(r), a * math.sin(r) + b * math.cos(r)
    b, c = b * math.cos(p) - c * math.sin(p), b * math.sin(p) + c * math.cos(p)
    return a * math.cos(y) + c * math.sin(y), b, -a * math.sin(y) + c * math.cos(y)


def planes(row):
    if row["shape"] == "box":
        sides = [(turn_of(row, tuple(s if i == k else 0 for i in range(3))), row["size"][k] / 2) for k in range(3) for s in (1, -1)]
        return [(normal, sum(n * o for n, o in zip(normal, row["origin"], strict=False)) + half) for normal, half in sides]
    out = []
    for face in row["faces"]:
        a, b, c = (row["points"][i] for i in face[:3])
        u, v = [q - p for p, q in zip(a, b, strict=False)], [q - p for p, q in zip(a, c, strict=False)]
        n = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
        size = math.sqrt(sum(x * x for x in n))
        if size > 1e-9:
            n = tuple(x / size for x in n)
            middle = sum(k * sum(p[i] for p in row["points"]) / len(row["points"]) for i, k in enumerate(n))
            n = n if middle <= sum(p * q for p, q in zip(n, a, strict=False)) else tuple(-x for x in n)
            out.append((n, max(sum(p * q for p, q in zip(n, at, strict=False)) for at in row["points"]) + sum(p * q for p, q in zip(n, row["origin"], strict=False))))
    return out


def swung(leaf, turn):
    wide, high, thick = leaf["size"]
    halves = 2 if wide > 2.0 else 1
    out = []
    for i in range(halves):
        hand = leaf["axis"] * (1 if i == 0 else -1)
        hinge = [p + (turn_of(leaf, (leaf["axis"] * wide, 0, 0))[k] if i else 0.0) for k, p in enumerate(leaf["pivot"])]
        for along in (0.1, 0.5, 0.96):
            for deep in (-0.45, 0.45):
                for up in (0.15, 0.5, 0.92):
                    rest = turn_of(leaf, (hand * along * wide / halves, 0.0, deep * thick))
                    off = turn_of({"yaw": 0.0}, [o - p for o, p in zip(leaf["origin"], leaf["pivot"], strict=False)])
                    nx, nz = FACES[leaf["face"]]
                    ahead = off[0] * nx + off[2] * nz
                    at = turn_of({"yaw": turn * hand}, (rest[0] + ahead * nx, 0.0, rest[2] + ahead * nz))
                    out.append((hinge[0] + at[0], up * high, hinge[2] + at[2]))
    return out


class AnOpenSide(unittest.TestCase):
    TOLD: ClassVar[dict] = {
        "north": "The building was formerly supported by walls in poor shape, the northern part of the roof has fallen down, ruined by the years and a termite colony.",
        "east": "A section of roof attached to the tavern still covers part of the interior. The ceiling nearest to the east edge of the building is completely missing.",
    }
    UNTOLD = (
        "The roof has partly collapsed due to damage from a fire. The walls to the east and north carry what is left of the ceiling.",
        "The broken walls barely provide enough support for the collapsing roof, and the beds are in no better condition than the walls they stand next to.",
        "The roof has partly collapsed. The northern part of the roof has fallen. The southern part of the roof has fallen.",
    )

    def said(self, text, hand=None):
        step = world({"1": {}}, said={"1": text}, terrain="INDOORS", hand={"1": hand} if hand else None)
        step.catalogue.rooms["1"]["name"] = "Old House"
        step.catalogue.rooms["1"]["fields"]["name"] = ["Old House"]
        return kit_house.roof_open_side(step, "1")

    def test_the_words_that_say_which_part_of_a_half_roof_is_gone_name_the_open_side(self):
        for side, text in self.TOLD.items():
            with self.subTest(side=side):
                self.assertEqual(self.said(text), side)

    def test_words_that_name_what_stands_no_side_or_two_sides_leave_the_side_empty(self):
        for text in self.UNTOLD:
            with self.subTest(text=text):
                self.assertEqual(self.said(text), "")

    def test_a_hand_row_says_the_side_before_the_words_do(self):
        self.assertEqual(self.said(self.UNTOLD[0], {"roof_open_side": "west"}), "west")
        self.assertEqual(self.said(self.TOLD["north"], {"roof_open_side": "south"}), "south")


def slope_rows(rows, x, z):
    middles = [[sum(axis) / len(axis) for axis in zip(*plain_houses.corners_of(row), strict=True)] for row in rows if row.get("layer") == "roof"]
    return sum(1 for at in middles if at[0] * x > 1.0 and at[2] * z > 2.0)


class AFallenSlope(unittest.TestCase):
    WHOLE = "ruin-stone-roofed-0.0.front-0.1.back"
    FALLEN = "ruin-stone-roofed-0.0.front-0.1.no_right.back"

    def test_a_design_holds_its_fallen_slope_in_its_name(self):
        design = kit_house.Design.read(self.FALLEN)
        self.assertEqual((design.name, design.cells[(0, 1)], design.fallen), (self.FALLEN, ("back",), frozenset({((0, 1), "right")})))

    def test_the_north_slope_is_gone_over_the_western_room_and_no_other_slope(self):
        whole, fallen = (plain_houses.built(name)["placements"] for name in (self.WHOLE, self.FALLEN))
        self.assertGreater(slope_rows(whole, 1, -1), 0)
        self.assertEqual(slope_rows(fallen, 1, -1), 0)
        self.assertGreater(slope_rows(fallen, -1, -1), 0)
        self.assertGreater(slope_rows(fallen, -1, 1), 0)
        self.assertGreater(slope_rows(fallen, 1, 1), 0)

    def test_a_ruins_roof_loses_the_slope_the_room_under_it_names(self):
        door = ("EXIT", "DOOR")
        step = world({"1": {"east": way(["3"], door), "west": way(["2"])}, "2": {"east": way(["1"])}, "3": {"west": way(["1"], door)}}, terrain="INDOORS",
                     hand={"2": {"roof_state": "half", "roof_open_side": "north"}})
        with mock.patch.object(kit_house, "kind_of", return_value="ruin"), mock.patch.object(kit_house, "wall_of", return_value="stone"):
            design = kit_house.design_of(step, ["1", "2"], [], {"room": "1", "dir": "east"}, [("1", "east", "3")])
        self.assertEqual(design.name, "ruin-stone-roofed-0.0.front-0.1.no_right")


class Words(unittest.TestCase):
    FRONT: ClassVar[dict] = {"room": "2", "dir": "west", "to": "1", "door": True}

    def design(self, name, said, state="worn", looks=("cabin",), people="", door=False):
        step = town(3, hand={"2": {"materials": {"state": state}}}, said={"2": said}, names={"2": name})
        if door:
            for rid, side, to in (("2", "east", "3"), ("3", "west", "2")):
                step.catalogue.rooms[rid]["exits"][side] = way([to], ("EXIT", "DOOR"))
        with mock.patch.object(step, "resolve", return_value={"materials": {"state": state}}), \
                mock.patch.object(step.sky, "look_sky", return_value=room_sky.ROOFED):
            return kit_house.design_of(step, ["2"], list(looks), self.FRONT, kit_house.exit_ways(step, ["2"]), people)

    def test_a_poor_house_is_ramshackle_by_its_words_and_only_where_its_reading_is_worn(self):
        said = "The hut leans drunkenly against a tree. Its roof is haphazard."
        self.assertEqual(self.design("A Hunting Cabin", said).state, "ramshackle")
        self.assertEqual(self.design("A Hunting Cabin", said, state="").state, "kept")
        self.assertEqual(self.design("A Hunting Cabin", "A clean room. A staff leans in the corner.").state, "old")
        self.assertEqual(self.design("A Small Shack", "A clean room.").state, "ramshackle")
        self.assertEqual(self.design("A Watchtower", "The tower leans.", looks=("tower_mannish",)).state, "old")

    def test_a_house_whose_reading_says_defiled_is_drawn_old_as_a_worn_one_is(self):
        said = "A clean room."
        for state in ("worn", "neglected", "abandoned", "ruined", "defiled"):
            self.assertEqual(self.design("A Hunting Cabin", said, state=state).state, "old", state)
        self.assertEqual(self.design("A Hunting Cabin", said, state="").state, "kept")

    def test_a_ruin_has_a_leaf_only_where_its_way_shuts_and_a_roof_only_where_its_words_keep_one(self):
        self.assertEqual(self.design("Old Ruins", "Rubble.").name, "ruin-stone-old-0.0.front_open.back_open")
        self.assertEqual(self.design("Old Ruins", "Rubble.", door=True).name, "ruin-stone-old-0.0.front_open.back")
        self.assertEqual(self.design("Old Ruins", "Half of the roof lies on the floor.").state, "roofed")
        self.assertEqual(self.design("A Cabin", "Neat.", state="").gaps, frozenset())

    def test_a_building_open_to_the_air_is_a_shed_with_that_part_open(self):
        design = self.design("Log Area", "Within this large open-air building logs lie in piles.", state="")
        self.assertEqual((design.kind, design.airy), ("shed", {(0, 0)}))
        self.assertEqual(self.design("Log Area", "The sliding wall of this building is closed.", state="").airy, frozenset())

    def test_the_people_of_the_place_decide_what_is_built(self):
        for looks, kind in ((("cottage",), "roundhouse"), (("cabin",), "hall"), (("barn",), "byre")):
            self.assertEqual(self.design("A Dark Spot", "Dark.", looks=looks, people=door_models.DUNLAND_CULTURE).kind, kind)
            self.assertEqual(self.design("A Dark Spot", "Dark.", looks=looks).kind, looks[0])


class FallenRoof(unittest.TestCase):
    TEXTS: ClassVar[dict] = {
        "18841": (
            "This is one of the most ruined and desolate places you have seen in Fornost. It\n"
            "looks as if it has once been a large house of entertainment, but the roof has\n"
            "fallen in at many places, and the stairs are steep, rugged and broken. There is\n"
            "a huge fireplace in the room and the chimney is blackened with smoke; but no\n"
            "warm blaze lights it up now. The white feathery dust of burnt wood is still\n"
            "strewn over the hearth, but the stove is cold, and all is dark and gloomy.\n"
        ),
        "7229": (
            "The light forest changes into grassy plains further to the south. North of here\n"
            "however you see a deserted hut that seem to have been empty for a long time. The\n"
            "roof has fallen in at one place and all windows on this side are broken and so\n"
            "is the door. Perhaps it was once the home of a local farmer.\n"
        ),
        "6903": (
            "A twisting natural tunnel winds through the rock here. To the east you see a\n"
            "great pile of rubble where the roof has fallen in. A small crawlway leads\n"
            "downward and to the south.\n"
        ),
        "3917": (
            "You have entered the legendary Great Library of Fornost, which before its ruin\n"
            "nine hundred years ago held the largest collection of books and scrolls in\n"
            "this part of the world. Nowadays, it is not nearly as impressive, although once\n"
            "again the library has managed to gain a good reputation among human scholars. A\n"
            "massive staircase leads up to the collection itself.\n"
        ),
    }

    def place(self, name, text, terrain):
        step = world({"1": {}}, said={"1": text}, terrain=terrain)
        step.catalogue.rooms["1"]["name"] = name
        step.catalogue.rooms["1"]["fields"]["name"] = [name]
        return step

    SAID: ClassVar[dict] = {
        kit_house.WHOLE: (
            "Through a hole in the roof the smoke of the fire finds its way out.",
            "The roof looks as if it could collapse at any moment.",
            "The roof has not fallen in.",
            "North of here you see a deserted hut. The roof has fallen in at one place.",
            "A ladder leads up to a hole in the ceiling.",
        ),
        kit_house.HOLED: (
            "There are many holes in the roof.",
            "The roof has gaping holes and the wind blows through them.",
            "The roof has caved in slightly in several places.",
        ),
        kit_house.HALF: (
            "The roof has fallen in at many places.",
            "The roof has partly collapsed.",
            "Half of the roof lies on the floor.",
            "There are holes in the roof. Large parts of the roof are missing.",
        ),
        kit_house.GONE: ("The roof has fallen in.", "The entire roof of the house has collapsed.", "The roof has long since gone. The roof has caved in."),
    }

    def test_the_words_of_a_room_say_how_much_of_its_roof_is_left(self):
        for state, texts in self.SAID.items():
            for text in texts:
                with self.subTest(text=text):
                    step = self.place("Old House", text, "INDOORS")
                    self.assertEqual(kit_house.roof_state(step, "1"), state)
                    self.assertEqual(kit_house.named_ruin(step, ["1"]), state == kit_house.GONE)
                    self.assertEqual(kit_house.roof_state(self.place("Outside an Old House", text, "INDOORS"), "1"), kit_house.WHOLE)
                    self.assertEqual(kit_house.roof_state(self.place("Old House", text, "FIELD"), "1"), kit_house.WHOLE)

    def test_a_roofed_room_writes_its_roof_for_the_game_and_any_other_room_writes_none(self):
        for state, texts in self.SAID.items():
            step = self.place("Old House", texts[0], "INDOORS")
            self.assertEqual(kit_house.roof_fact(step, "1"), state)
        self.assertEqual(kit_house.roof_fact(self.place("Old House", "The roof has fallen in.", "FIELD"), "1"), "")
        step = self.place("Old House", "A clean room.", "INDOORS")
        with mock.patch.object(step.sky, "look_sky", return_value=room_sky.OPEN):
            self.assertEqual(kit_house.roof_fact(step, "1"), "")

    def test_a_ruin_whose_words_leave_its_roof_whole_has_no_known_roof_unless_a_hand_row_says_so(self):
        self.assertEqual(kit_house.roof_fact(self.place("A Ruined Tower", "A stone staircase spirals up.", "INDOORS"), "1"), "")
        self.assertEqual(kit_house.roof_fact(self.place("A Ruined Tower", "There are many holes in the roof.", "INDOORS"), "1"), kit_house.HOLED)
        step = world({"1": {}}, said={"1": "A stone staircase spirals up."}, terrain="INDOORS", hand={"1": {"roof_state": "whole"}})
        step.catalogue.rooms["1"]["name"] = "A Ruined Tower"
        step.catalogue.rooms["1"]["fields"]["name"] = ["A Ruined Tower"]
        self.assertEqual(kit_house.roof_fact(step, "1"), kit_house.WHOLE)

    def test_a_hand_row_that_says_unknown_leaves_the_roof_unwritten_and_changes_no_drawn_house(self):
        for text, state in (("A clean room.", kit_house.WHOLE), ("There are many holes in the roof.", kit_house.HOLED), ("The roof has fallen in.", kit_house.GONE)):
            with self.subTest(text=text):
                step = world({"1": {}}, said={"1": text}, terrain="INDOORS", hand={"1": {"roof_state": "unknown"}})
                self.assertEqual(kit_house.roof_fact(step, "1"), "")
                self.assertEqual(kit_house.roof_state(step, "1"), state)
                self.assertEqual(kit_house.roof_over(step, ["1"]), state)
                self.assertNotIn("unknown", kit_house.ROOF_STATES)

    def test_a_hand_row_says_the_state_before_the_words_do(self):
        for state in kit_house.ROOF_STATES:
            step = world({"1": {}}, said={"1": "The roof has fallen in."}, terrain="INDOORS", hand={"1": {"roof_state": state}})
            self.assertEqual(kit_house.roof_state(step, "1"), state)

    def test_a_house_of_several_rooms_has_the_worst_roof_any_of_them_tells(self):
        step = world({"1": {}, "2": {}}, said={"1": "There are many holes in the roof.", "2": "A clean room."}, terrain="INDOORS")
        self.assertEqual([kit_house.roof_over(step, rooms) for rooms in (["2"], ["1", "2"], ["2", "1"])], [kit_house.WHOLE, kit_house.HOLED, kit_house.HOLED])

    def test_only_a_roof_that_is_gone_takes_the_lid_off_a_house_that_asks_for_no_model(self):
        for state, texts in self.SAID.items():
            for text in texts:
                for asked in (False, True):
                    with self.subTest(text=text, asked=asked), mock.patch.object(map_buildings, "asked", return_value=asked):
                        self.assertEqual(map_buildings.under_no_lid(self.place("Old House", text, "INDOORS"), ["1"]), state == kit_house.GONE and not asked)

    def test_an_open_place_by_its_own_whole_text_gets_no_lid(self):
        for name, key in (("Jester's Corner", "mume:12294030"), ("Overgrown Garden", "mume:149116"), ("A Nice Garden", "mume:13090347")):
            with self.subTest(name=name):
                step = self.place(name, "A street or a garden, open to the sky.", "CITY")
                step.catalogue.keys["1"] = key
                self.assertTrue(map_buildings.under_no_lid(step, ["1"]))
        self.assertFalse(map_buildings.under_no_lid(self.place("Old House", "A clean room.", "INDOORS"), ["1"]))
        self.assertFalse(map_buildings.under_no_lid(self.place("Gordun's Animal Market", "A barn.", "CITY"), ["1"]))

    def test_an_open_place_is_open_to_the_sky_and_not_indoor(self):
        cases = (("Jester's Corner", "mume:12294030"), ("Overgrown Garden", "mume:149116"), ("A Nice Garden", "mume:13090347"))
        for name, key in cases:
            with self.subTest(name=name):
                step = world({"1": {}}, said={"1": "A street or a garden, open to the sky."}, terrain="CITY",
                             hand={"1": {"environment": "interior", "sky": "roofed", "look_sky": "roofed"}})
                step.catalogue.keys["1"] = key
                step.sky.forget()
                self.assertEqual((step.sky.sky("1"), step.sky.look_sky("1"), step.sky.indoor("1")),
                                 ("open", "open", False))

    def test_a_houses_wall_material_follows_the_base_table_and_a_hand_row(self):
        for reading in ("hewn_rock", "granite", "marble"):
            with self.subTest(reading=reading):
                step = world({"1": {}}, said={"1": "A clean room."}, terrain="INDOORS",
                             hand={"1": {"materials": {"walls": reading}}})
                self.assertEqual(kit_house.wall_of(step, ["1"], "farmhouse"), "limewash")
        hand = world({"1": {}}, said={"1": "A clean room."}, terrain="INDOORS",
                     hand={"1": {"materials": {"walls": "dressed_stone"}}})
        self.assertEqual(kit_house.wall_of(hand, ["1"], "farmhouse"), "stone")

    def test_a_ruin_keeps_the_roof_its_words_still_see(self):
        for text, state in (("As opposed to the rest of these ruins, this room is intact. The ceiling is white.", "roofed"), ("The roof is still whole.", "roofed"), ("Half of the roof lies on the floor.", "roofed"), ("Rubble.", "old"), ("The roof has fallen in.", "old")):
            with self.subTest(text=text):
                self.assertEqual(kit_house.state_of(self.place("Ruined Kitchen", text, "INDOORS"), ["1"], "ruin"), state)

    def test_a_room_whose_words_say_it_is_intact_is_no_ruin_for_its_name_alone(self):
        text = "As opposed to the rest of these ruins, this room is intact. The ceiling is white."
        step = self.place("Ruined Kitchen", text, "INDOORS")
        self.assertEqual(kit_house.house_type.kind_of(kit_house.told_by(step, ["1"])), "ruin")
        step.catalogue.keys["1"] = "mume:2565337"
        self.assertEqual((kit_house.told_by(step, ["1"]).type, kit_house.told_by(step, ["1"]).by), ("house", "decided"))
        self.assertNotEqual(kit_house.house_type.kind_of(kit_house.told_by(step, ["1"])), "ruin")

    def test_timber_lies_under_a_broken_roof_and_under_no_other(self):
        for state, texts in self.SAID.items():
            for text in texts:
                with self.subTest(text=text):
                    self.assertEqual("roof_timbers" in [made["kind"] for made in word_rules.derive(self.place("Old House", text, "INDOORS").catalogue, "1")], state in (kit_house.HOLED, kit_house.HALF))

    def test_no_timber_lies_in_a_ruin_nor_where_nothing_wooden_came_down(self):
        broken = "The roof has partly collapsed."
        for name, text in (("A Ruined House", broken), ("Old House", "The roof is composed of branches and gaping holes."), ("Old House", broken + " Many stones of the roof lie about."), ("Old House", "There is a poor patching of holes in the roof.")):
            with self.subTest(name=name, text=text):
                self.assertNotIn("roof_timbers", [made["kind"] for made in word_rules.derive(self.place(name, text, "INDOORS").catalogue, "1")])

    def test_a_house_told_to_have_lost_half_its_roof_is_no_ruin_without_one(self):
        step = self.place("Abandoned Building", self.TEXTS["18841"], "INDOORS")
        self.assertEqual(kit_house.roof_state(step, "1"), kit_house.HALF)
        self.assertFalse(kit_house.named_ruin(step, ["1"]))

    def test_an_open_place_seen_from_here_and_a_tunnel_keep_their_own_roof(self):
        for name, room, terrain in (("Outside a Deserted Hut", "7229", "FIELD"), ("A Dark Tunnel", "6903", "TUNNEL")):
            with self.subTest(room=room):
                step = self.place(name, self.TEXTS[room], terrain)
                self.assertFalse(kit_house.named_ruin(step, ["1"]))
        self.assertFalse(kit_house.named_ruin(self.place("Outside a Deserted Hut", self.TEXTS["7229"], "INDOORS"), ["1"]))
        self.assertFalse(kit_house.named_ruin(self.place("A Dark Tunnel", self.TEXTS["6903"], "INDOORS"), ["1"]))

    def test_another_building_a_past_ruin_and_a_negation_are_no_fallen_roof(self):
        other = "North of here you see a deserted hut that has been empty for some time. The roof has fallen in at one place."
        cases = (
            ("In the Field", other),
            ("The Entrance of the Library", self.TEXTS["3917"]),
            ("Old House", "The roof has not fallen in."),
            ("Derelict Shed", "The shed appears aged and unsafe, with the roof caved in slightly in several places."),
            ("Derelict Shed", "The roof has slightly fallen in."),
            ("Old House", "No part of the roof has fallen in."),
        )
        for name, text in cases:
            with self.subTest(text=text):
                self.assertFalse(kit_house.named_ruin(self.place(name, text, "INDOORS"), ["1"]))


if __name__ == "__main__":
    unittest.main()
