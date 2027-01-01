import os
import sys
import types
import unittest
from typing import ClassVar
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.room_rules import wall_kits
from bake.inputs import folk  # noqa: E402
from bake.edges import doorway_openings, way_opening, way_sides  # noqa: E402
from tests.test_door_local_parity import world_of  # noqa: E402

KITS = {
    "schema": 1, "roofed": {}, "places": {}, "varied_share": 0.5, "windows": {}, "solid_for_art": [], "whole_files": "../whole/", "look_leaves": {},
    "leaves": {"timber_gate": {"file": "shared/timber-leaf", "size": [1.5, 3.0, 0.25], "pair": True}},
    "kits": {
        "hall": {"base": "worked", "files": {"wall": "hall/wall", "gate": "hall/gate"},
                 "own_leaf": {"file": "hall/leaf", "size": [1.1, 2.0, 0.25], "pair": False},
                 "named_leaves": [{"has": ["oak"], "file": "hall/leaf-oak", "size": [1.25, 2.5, 0.125], "pair": True}],
                 "gate_leaves": {"gate_hewn": {"file": "hall/leaf-wide", "size": [2.0, 2.5, 0.125], "pair": True,
                                               "finishes": {"tin": [0.5, 0.6, 0.7], "lead": [0.2, 0.3, 0.4]}}}},
        "bower": {"base": "worked", "leaf": "none", "files": {"wall": "bower/wall", "gate": "bower/gate"}},
        "bare": {"base": "worked", "files": {"wall": "bare/wall"}},
    },
}
LEAVES = {"wallkits/hall/leaf": {"width": 1.1, "height": 2.0, "shape": "square", "depth": 0.25},
          "wallkits/hall/leaf-oak": {"width": 1.25, "height": 2.5, "shape": "arch", "depth": 0.125},
          "wallkits/hall/leaf-wide": {"width": 2.0, "height": 2.5, "shape": "arch", "depth": 0.125},
          "wallkits/shared/timber-leaf": {"width": 1.5, "height": 3.0, "shape": "square", "depth": 0.25}}
FOLK = {"base": {"storey": 4.0, "rise": 4.0}, "default": "tall",
        "folks": {"tall": {"k": 1.0, "door_tall": [2.25, 3.0], "door_wide": [1.25, 2.5]},
                  "small": {"k": 0.5, "door_tall": [1.5, 2.0], "door_wide": [1.0, 2.0]},
                  "sea": {"size_as": "small"}},
        "words": {"smallfolk": "small", "seafarer": "sea"}}
ROOMS = {"1": {"cell": [0, 0, 0], "exits": {"east": "2"}}, "2": {"cell": [1, 0, 0], "exits": {"west": "1"}}}
SQUARE = {"width": 1.1, "height": 2.0, "shape": "square", "depth": 0.5}
ARCH = {"width": 2.5, "height": 2.5, "shape": "arch", "depth": 0.5}
WEAR = {"kit": "hall", "look": "", "family": "worked", "walls": ""}


def edge(**more):
    record = {"key": "1:east|2:west", "a": "1", "b": "2", "dir_a": "east", "dir_b": "west", "exit_a": True, "exit_b": True, "way_kind": "open"}
    record.update(more)
    return record


def door(**more):
    held = {"leaf": "plank", "material": "timber", "size": 1.0}
    held.update(more)
    return held


class MadeUpSides(unittest.TestCase):
    rooms = ROOMS

    def setUp(self):
        for held in (mock.patch.object(wall_kits, "table", lambda: KITS), mock.patch.object(folk, "table", lambda: FOLK),
                     mock.patch.object(doorway_openings, "document", lambda: {"openings": {}, "leaves": LEAVES})):
            held.start()
            self.addCleanup(held.stop)
        self.step = world_of(self.rooms)

    def piece(self, rid):
        return dict.__getitem__(self.step.layout.rooms, rid)

    def row(self, **more):
        return way_sides.row(self.step, edge(**more))


class FractionalDoors(MadeUpSides):
    def test_paired_door_on_a_short_frontage(self):
        for side, back, centre, size, cell, expected in (
                ("east", "west", [0, 1/3], [1, 1/3], [1, 0, 0], [-8, 5.333]),
                ("north", "south", [-1/3, 0], [1/3, 1], [0, 1, 0], [-5.333, -8])):
            self.step = world_of({"1": {"cell": [0, 0, 0], "size": size, "centre": centre, "exits": {side: "2"}},
                                  "2": {"cell": cell, "exits": {back: "1"}}})
            self.step.catalogue.exits_of("1")[side]["flags"].append("DOOR")
            args = dict(door=door(), way_kind="door", dir_a=side, dir_b=back, key=f"1:{side}|2:{back}")
            faces = self.row(**args)["faces"]
            self.assertEqual(faces["b"]["window"]["at"], expected)
            self.assertEqual(sum(abs(v) for v in faces["a"]["window"]["at"]), 8)
            self.piece("2")["centre"] = [5, 5]
            self.assertEqual(sum(abs(v) for v in self.row(**args)["faces"]["b"]["window"]["at"]), 8)


class SharedStretch(MadeUpSides):
    def offset_rooms(self, storey=0):
        self.step = world_of({"1": {"cell": [0, 0, 0], "size": [1, 2], "centre": [0, 0.5], "exits": {"east": "2"}},
                              "2": {"cell": [1, 1, storey], "size": [1, 1.5], "centre": [1, 1.25], "exits": {"west": "1"}}})
        for rid, side in (("1", "east"), ("2", "west")):
            self.step.catalogue.exits_of(rid)[side]["flags"].append("DOOR")

    def middles(self, row):
        out = []
        for face in row["faces"].values():
            piece = self.piece(face["room"])
            out.append(piece["centre"][1] * 16 + face["window"]["at"][1] * piece["size"][1])
        return out

    def test_open_landing_meets_a_street_only_on_its_dry_bank(self):
        self.step = world_of({"1": {"cell": [0, 0, 0], "size": [1, 2], "centre": [0, 0], "exits": {"east": "2"}},
                              "2": {"cell": [1, 0, 0], "centre": [1, -0.5], "exits": {"west": "1"}},
                              "3": {"cell": [0, -1, -1], "size": [1, 0.5], "centre": [0, -0.75]}})
        self.piece("1")["under"] = ["3"]
        self.step.floors = types.SimpleNamespace(water_terrain=lambda rid: "WATER")
        self.assertEqual(self.middles(self.row()), [-8.0, -8.0])
        self.step.overlay.rooms = lambda: {"1": {"open_over_water": True}}
        made = self.row()
        self.assertTrue(made["on_bank"])
        self.assertEqual(self.middles(made), [-4.0, -4.0])
        self.step.floors.water_terrain = lambda rid: "CITY"
        self.assertEqual(self.middles(self.row()), [-8.0, -8.0])

    def test_a_doored_way_stands_on_the_stretch_whoever_draws_it(self):
        self.offset_rooms()
        hand = {"face": "a", "space": "space:x", "piece": "door", "hand_front": {"along": 5.0}}
        model = {"space": "space:x", "piece": "house", "entrance_model": "cabin", "face": "a"}
        for more in ({"way_kind": "door"}, {"way_kind": "portal", "portal": hand}, {"way_kind": "portal", "portal": model}):
            for middle in self.middles(self.row(door=door(), **more)):
                self.assertAlmostEqual(middle, 16.0, delta=0.02)

    def test_a_way_of_any_kind_stands_on_the_stretch_without_a_door(self):
        self.offset_rooms()
        for rid, side in (("1", "east"), ("2", "west")):
            self.step.catalogue.exits_of(rid)[side]["flags"].remove("DOOR")
        portal = {"face": "a", "space": "space:x", "piece": "window"}
        gate = {"piece": "gate", "opening": SQUARE}
        ways = [{"way_kind": way} for way in (*way_sides.KINDS, "open", None)]
        for more in (*ways, {"closure_a": {"mouth": True}}, {"way_kind": "portal", "portal": portal}, {"way_kind": "arch", "doorway": gate}):
            made = self.row(**more)
            self.assertEqual(made["states"], ["open"])
            for middle in self.middles(made):
                self.assertAlmostEqual(middle, 16.0, delta=0.02, msg=str(more))

    def test_rooms_on_two_storeys_keep_a_window_each(self):
        self.offset_rooms(storey=1)
        self.assertIsNone(way_sides.shared_stretch(self.step, self.row(door=door(), way_kind="door")["faces"]))

    def across_a_gap(self, a, b, dir_a, dir_b):
        step = world_of({"1": dict(a, exits={dir_a: "2"}), "2": dict(b, exits={dir_b: "1"})})
        row = way_sides.row(step, edge(key=f"1:{dir_a}|2:{dir_b}", dir_a=dir_a, dir_b=dir_b))
        return [row["faces"][face]["window"]["at"] for face in ("a", "b")]

    def test_a_window_across_a_gap_stays_in_the_middle_of_each_rooms_own_side(self):
        a = {"cell": [0, 0, 0], "size": [1.0, 0.5]}
        b = {"cell": [0, -2, 0], "centre": [-0.5, -1.5], "size": [0.5, 1.0]}
        self.assertEqual(self.across_a_gap(a, b, "south", "north"), [[0.0, -8.0], [0.0, 8.0]])

    def test_a_window_across_a_gap_on_east_and_west_sides_stays_in_each_middle(self):
        a = {"cell": [0, 0, 0], "size": [0.5, 3.0]}
        b = {"cell": [1, 1, 0], "centre": [1.0, 1.0], "size": [0.5, 1.0]}
        self.assertEqual(self.across_a_gap(a, b, "east", "west"), [[8.0, 0.0], [-8.0, 0.0]])

    def test_rooms_apart_that_do_not_face_each_other_keep_a_window_each(self):
        a = {"cell": [0, 0, 0], "size": [1.0, 1.0]}
        b = {"cell": [3, -2, 0], "size": [1.0, 1.0]}
        self.assertEqual(self.across_a_gap(a, b, "south", "north"), [[0.0, -8.0], [0.0, 8.0]])


class WhichRecordsAreWaysThroughASide(MadeUpSides):
    def test_a_side_without_an_exit_has_no_row(self):
        self.assertEqual(self.row(exit_a=False, exit_b=False), {})

    def test_a_way_up_or_down_has_no_row(self):
        self.assertEqual(self.row(dir_a="up", dir_b="down"), {})

    def test_an_exit_on_either_face_makes_the_row(self):
        for a, b in ((True, False), (False, True), (True, True)):
            self.assertEqual(self.row(exit_a=a, exit_b=b)["key"], "1:east|2:west")

    def test_the_section_holds_the_rows_by_edge_key_and_only_the_ways(self):
        made = way_sides.section(self.step, [edge(), edge(key="1:up|", dir_a="up"), edge(key="shut", exit_a=False, exit_b=False)])
        self.assertEqual((made["schema"], list(made["rows"])), (way_sides.SCHEMA, ["1:east|2:west"]))


class TheKindOfAWay(MadeUpSides):
    def test_each_way_kind_has_its_side_kind_and_any_other_is_open(self):
        for way, kind in (("door", "door"), ("hidden", "door"), ("gate", "gate"), ("gateway", "arch"), ("arch", "arch"), ("portal", "portal"),
                          ("ford", "ford"), ("cleft", "cleft"), ("open", "open"), ("slope", "open"), (None, "open")):
            self.assertEqual(self.row(way_kind=way)["kind"], kind, way)

    def test_a_caves_mouth_on_either_face_is_a_mouth_unless_the_way_is_named(self):
        for f in ("a", "b"):
            self.assertEqual(self.row(**{"closure_" + f: {"mouth": True}})["kind"], "mouth")
        self.assertEqual(self.row(way_kind="door", closure_a={"mouth": True})["kind"], "door")
        self.assertEqual(self.row(closure_a={"mouth": False})["kind"], "open")


class TheWindow(MadeUpSides):
    def window(self, **more):
        return self.row(**more)["faces"]["a"]["window"]

    def test_every_kind_but_a_door_has_its_own_window(self):
        for way, kind in (("gate", "gate"), ("arch", "arch"), ("portal", "portal"), ("ford", "ford"), ("cleft", "cleft"), ("open", "open")):
            got = self.window(way_kind=way)
            self.assertEqual([got["width"], got["height"]], way_sides.WINDOWS[kind])
        mouth = self.window(closure_a={"mouth": True})
        self.assertEqual([mouth["width"], mouth["height"]], way_sides.WINDOWS["mouth"])

    def test_a_door_is_the_least_door_of_the_folk_of_the_face_it_hangs_on(self):
        small, tall = dict(WEAR, culture="smallfolk"), dict(WEAR, culture="tall")
        got = self.window(way_kind="door", door=door(), kit_a=small, kit_b=tall)
        self.assertEqual((got["width"], got["height"]), (1.0, 1.5))
        other = self.window(way_kind="door", door=door(face="b"), kit_a=small, kit_b=tall)
        self.assertEqual((other["width"], other["height"]), (1.25, 2.25))

    def test_the_kit_word_names_the_folk_where_no_culture_does(self):
        for kit in ("small", "small_house"):
            got = self.window(way_kind="door", door=door(), kit_a=dict(WEAR, kit=kit))
            self.assertEqual((got["width"], got["height"]), (1.0, 1.5), kit)

    def test_a_people_sized_as_another_has_that_peoples_door(self):
        got = self.window(way_kind="door", door=door(), kit_a=dict(WEAR, culture="seafarer"))
        self.assertEqual((got["width"], got["height"]), (1.0, 1.5))

    def test_no_folk_named_is_the_default_row(self):
        got = self.window(way_kind="door", door=door())
        self.assertEqual((got["width"], got["height"]), (1.25, 2.25))

    def test_the_doors_own_size_widens_the_folks_door_and_never_raises_it(self):
        got = self.window(way_kind="door", door=door(size=2.0))
        self.assertEqual((got["width"], got["height"]), (2.5, 2.25))
        self.assertEqual(self.row(way_kind="door", door=door(size=2.0))["leaf"]["size"], [2.5, 2.25])

    def test_a_doorway_pieces_opening_is_the_window_whatever_the_kind_or_the_doors_size(self):
        for way in ("door", "gate", "open"):
            made = self.row(way_kind=way, door=door(size=2.0), doorway={"piece": "gate", "opening": SQUARE})
            got = made["faces"]["a"]["window"]
            self.assertEqual((got["width"], got["height"]), (1.1, 2.0), way)
            self.assertEqual((made["opening"], made["leaf"]["size"]), (SQUARE, [1.1, 2.0]))

    def test_an_opening_without_a_size_is_no_opening(self):
        made = self.row(way_kind="gate", doorway={"piece": "gate", "opening": {"width": 0.0, "height": 2.0}})
        self.assertEqual(made["opening"], {})
        self.assertEqual(made["faces"]["a"]["window"]["width"], way_sides.WINDOWS["gate"][0])

    def test_both_faces_have_the_same_size(self):
        faces = self.row(way_kind="door", door=door(size=1.5))["faces"]
        self.assertEqual(faces["a"]["window"]["width"], faces["b"]["window"]["width"])
        self.assertEqual(faces["a"]["window"]["height"], faces["b"]["window"]["height"])


class WhereTheWindowStands(MadeUpSides):
    rooms = {"1": {"cell": [0, 0, 0], "centre": [0.0, 0.0], "size": [1.0, 3.0], "exits": {"east": "2"}},
             "2": {"cell": [1, 1, 0], "exits": {"west": "1"}}, "3": {"cell": [1, -1, 0]}}

    def test_a_unit_rooms_window_is_in_the_middle_of_its_side(self):
        self.assertEqual(self.row()["faces"]["b"]["window"]["at"], [-8.0, 0.0])

    def test_a_long_sides_window_is_on_the_stretch_its_exit_leads_across_in_single_precision(self):
        self.assertEqual(self.row()["faces"]["a"]["window"]["at"], [8.0, 5.333])

    def test_with_no_shared_stretch_the_window_is_in_the_middle_of_the_rooms_own_side(self):
        for placed in ({"centre": [1.75, 1.0]}, {"frame": "space:inn"}):
            self.piece("2").update(placed)
            faces = self.row()["faces"]
            self.assertEqual(faces["a"]["window"]["at"], [8.0, 0.0], placed)
            self.assertEqual(faces["b"]["window"]["at"], [-8.0, 0.0], placed)

    def test_a_room_a_storey_up_opens_over_the_room_its_exit_leads_down_to(self):
        self.piece("1").update(cell=[0, 0, 1], centre=[0.5, 0.0], size=[2.0, 1.0], exits={"south": "2"})
        self.piece("2").update(cell=[1, -1, 0], centre=[1.0, -1.0], size=[1.0, 1.0], exits={"north": "1"})
        def windows(**more):
            faces = way_sides.row(self.step, edge(key="1:south|2:north", dir_a="south", dir_b="north", **more))["faces"]
            return faces["a"]["window"]["at"], faces["b"]["window"]["at"]

        self.assertEqual(windows(), ([4.0, -8.0], [0.0, 8.0]))
        self.assertEqual(windows(way_kind="door", door=door()), ([0.0, -8.0], [0.0, 8.0]))
        self.piece("2").update(cell=[1, -1, -1])
        self.assertEqual(windows(), ([0.0, -8.0], [0.0, 8.0]))

    def test_a_portals_hand_front_stands_the_window_of_its_face_where_the_hand_put_the_mouth(self):
        made = self.row(portal={"face": "b", "hand_front": {"along": 5.25}})
        self.assertEqual(made["faces"]["b"]["window"]["at"], [-8.0, 5.25])
        self.assertEqual(made["faces"]["a"]["window"]["at"], [8.0, 5.333])
        self.assertEqual(self.row(portal={"face": "b", "hand_front": {"along": -7.5}})["faces"]["b"]["window"]["at"], [-8.0, -5.25])
        self.piece("2")["centre"] = [5.0, 5.0]
        apart = self.row(portal={"face": "b", "hand_front": {"along": 5.25}})["faces"]
        self.assertEqual((apart["a"]["window"]["at"], apart["b"]["window"]["at"]), ([8.0, 0.0], [-8.0, 5.25]))

    def test_a_hand_front_off_the_shared_stretch_never_moves_the_window_out_of_a_built_walls_opening(self):
        self.piece("1").update(centre=[0.0, 0.0], size=[1.0, 1.0])
        self.piece("2").update(centre=[1.0, 0.5], size=[1.0, 1.0])
        for along, built, at in ((0.0, "hall", 4.0), (4.5, "hall", 4.5), (0.0, "", 0.0)):
            faces = self.row(portal={"face": "a", "hand_front": {"along": along}}, **({"side_kit": built} if built else {}))["faces"]
            self.assertEqual((faces["a"]["window"]["at"], faces["b"]["window"]["at"]), ([8.0, at], [-8.0, -4.0]), (along, built))

    def test_a_gated_portals_hand_front_places_its_house_and_never_the_window(self):
        front = {"face": "b", "hand_front": {"along": -8.0}}
        self.assertEqual(self.row(portal=dict(front, gated=True))["faces"], self.row()["faces"])
        self.assertNotEqual(self.row(portal=front)["faces"], self.row()["faces"])

    def test_a_room_inside_its_neighbour_with_their_far_edges_level_shares_no_stretch_whatever_the_rounding(self):
        for noise in (-3e-5, 0.0, 3e-5):
            self.piece("1").update(centre=[1.0, 0.75], size=[0.5, 0.5])
            self.piece("2").update(centre=[0.75 + noise, 1.0], size=[1.0, 1.0])
            faces = self.row()["faces"]
            self.assertIsNone(way_sides.shared_stretch(self.step, faces), noise)
            self.assertEqual((faces["a"]["window"]["at"], faces["b"]["window"]["at"]), ([8.0, 0.0], [-8.0, 0.0]), noise)

    def test_a_neighbour_that_reaches_past_the_side_shares_a_stretch_on_every_side(self):
        for side, other in (("east", [1, 0]), ("west", [-1, 0]), ("north", [0, 1]), ("south", [0, -1])):
            k = way_sides.SIDES.index(side)
            rect, past = [0.0, 0.0, 1.0, 1.0], [*map(float, other), 1.0, 1.0]
            self.assertTrue(way_sides.reaches_over(rect, past, k), side)
            self.assertFalse(way_sides.reaches_over(rect, rect, k), side)
            self.assertFalse(way_sides.reaches_over(past, rect, k), side)

    def test_a_hand_front_said_in_world_units_is_written_in_the_units_of_its_rooms_own_side(self):
        for size, along, at in ((0.5, 1.5, 3.0), (2.0, 5.0, 2.5), (0.5, 4.0, 5.25)):
            self.piece("2")["size"] = [size, size]
            made = self.row(portal={"face": "b", "hand_front": {"along": along}})["faces"]["b"]["window"]["at"]
            self.assertEqual(made, [-8.0, at], (size, along))


class TheFaces(MadeUpSides):
    def test_one_face_per_room_that_has_the_side(self):
        self.assertEqual(sorted(self.row()["faces"]), ["a", "b"])
        self.assertEqual(sorted(self.row(key="1:east|", b="", dir_b="", exit_b=False, far="7")["faces"]), ["a"])

    def test_a_faces_far_room_is_the_other_face_or_the_one_face_records_far_and_none_without_an_exit(self):
        faces = self.row(exit_b=False)["faces"]
        self.assertEqual((faces["a"]["far"], faces["b"]["far"]), ("2", ""))
        self.assertEqual(self.row(key="1:east|", b="", dir_b="", exit_b=False, far="7")["faces"]["a"]["far"], "7")
        self.assertEqual(self.row(key="1:east|", b="", dir_b="", exit_b=False)["faces"]["a"]["far"], "")

    def test_a_row_keyed_by_other_faces_than_its_own_is_refused_with_its_room_named(self):
        with self.assertRaisesRegex(way_sides.BadRow, "room 1: the way 1:east\\|2:west is keyed by other faces"):
            self.row(b="", dir_b="", exit_b=False)
        with self.assertRaisesRegex(way_sides.BadRow, "room 2: .* no side of its own room"):
            self.row(key="|2:west", a="", dir_a="east", exit_a=False)

    def test_a_face_names_its_frame_and_the_worlds_is_world(self):
        self.piece("2")["frame"] = "space:inn"
        faces = self.row()["faces"]
        self.assertEqual((faces["a"]["frame"], faces["b"]["frame"]), ("world", "space:inn"))


class TheCoverOfASecretFace(MadeUpSides):
    SECRET = {"secret": True, "secret_a": True, "secret_b": False}

    def test_only_the_secret_face_is_covered_and_the_edge_step_names_no_look(self):
        faces = self.row(way_kind="hidden", door=door(), discovery=self.SECRET, kit_a=WEAR, kit_b=WEAR)["faces"]
        self.assertEqual((faces["a"]["secret"], faces["b"]["secret"]), (True, False))
        self.assertEqual((faces["a"]["covered"], faces["b"]["covered"]), (True, False))
        self.assertNotIn("cover", faces["a"])

    def test_a_door_its_words_describe_openly_stays_a_secret_drawn_with_no_cover(self):
        """ADR 0145: described openly changes the drawing only (no cover); the client treats it as unfound in every other respect, so the
        face stays `secret`, the one bake answer the exit's (exit_doors) also gives (MapPresentation.secret_door())."""
        faces = self.row(way_kind="hidden", door=door(described=True), discovery=dict(self.SECRET, covered_a=False, covered_b=False), kit_a=WEAR)["faces"]
        self.assertEqual((faces["a"]["secret"], faces["a"]["covered"]), (True, False))

    def test_a_way_with_no_discovery_has_no_secret_face(self):
        self.assertFalse(self.row()["faces"]["a"]["secret"])


class TheWayBehindAWaterfall(MadeUpSides):
    def falls(self, **fall):
        self.step.overlay = types.SimpleNamespace(rooms=lambda: {"1": {"waterfall": fall}})
        return self.row(way_kind="hidden", door=door(found_leaf="rock"), discovery=TheCoverOfASecretFace.SECRET)

    def test_a_face_behind_its_rooms_waterfall_opening_is_the_falls_and_the_other_face_is_not(self):
        made = self.falls(side="east", behind="opening")
        self.assertEqual((made["faces"]["a"].get("falls"), made["faces"]["b"].get("falls")), (True, None))
        self.assertIn("falls", made["by"])

    def test_a_waterfall_with_no_opening_behind_or_on_another_side_leaves_the_face_alone(self):
        for fall in ({"side": "east"}, {"side": "north", "behind": "opening"}, {"side": "east", "behind": ""}):
            made = self.falls(**fall)
            self.assertNotIn("falls", made["faces"]["a"], fall)
            self.assertNotIn("falls", made["by"], fall)


class ADoorInTheRock(MadeUpSides):
    def faced(self, pair, **more):
        return self.row(way_kind="hidden", door=door(found_leaf="rock", **more), class_pair=pair, discovery=TheCoverOfASecretFace.SECRET)["leaf"]

    def test_a_door_in_the_rock_is_laid_toward_the_one_face_outside(self):
        self.assertEqual(self.faced("land>under/level")["rock_face"], "a")
        self.assertEqual(self.faced("under>water/water")["rock_face"], "b")

    def test_two_faces_outside_or_two_under_rock_keep_the_hanging_rooms_side(self):
        for pair in ("land>city/level", "under>indoors/level", ""):
            self.assertNotIn("rock_face", self.faced(pair), pair)

    def test_faces_drawn_in_two_frames_each_hang_their_own_leaf(self):
        layout = self.step.layout
        with mock.patch.object(layout, "frame_of", lambda rid: "space:x" if str(rid) == "2" else way_sides.WORLD):
            self.assertNotIn("rock_face", self.faced("land>under/level"))

    def test_a_timber_door_is_not_turned(self):
        leaf = self.row(way_kind="door", door=door(), class_pair="land>under/level")["leaf"]
        self.assertNotIn("rock_face", leaf)


class TheLeaf(MadeUpSides):
    def test_a_door_mume_does_not_have_never_shuts(self):
        """hunt ways: a leaf the words or a hand give a way MUME has no door on stood shut and nothing could open it (11 rows): only a
        MUME door, on either face, gives the way its closed state."""
        self.assertEqual(self.row(way_kind="door", door=door())["states"], ["open"])
        self.step.catalogue.exits_of("2")["west"]["flags"].append("DOOR")
        self.assertEqual(self.row(way_kind="door", door=door())["states"], ["open", "closed"])

    def test_no_door_no_leaf_and_the_way_is_only_ever_open(self):
        made = self.row()
        self.assertEqual((made["leaf"], made["states"]), ({"kind": "none"}, ["open"]))

    def test_a_door_opens_and_closes_and_its_leaf_is_the_door_records(self):
        self.step.catalogue.exits_of("1")["east"]["flags"].append("DOOR")
        made = self.row(way_kind="door", door=door(leaf="boulder", material="rock", look="rock", family="natural", found_leaf="x", found_material="y", cover="z"))
        self.assertEqual(made["states"], ["open", "closed"])
        self.assertEqual({k: made["leaf"][k] for k in ("kind", "material", "look", "family", "found_leaf", "found_material", "cover", "pivot")},
                         {"kind": "boulder", "material": "rock", "look": "rock", "family": "natural", "found_leaf": "x", "found_material": "y",
                          "cover": "z", "pivot": "left"})

    def test_the_leaf_names_a_face_only_where_the_door_does(self):
        self.assertNotIn("face", self.row(way_kind="door", door=door())["leaf"])
        self.assertEqual(self.row(way_kind="door", door=door(face="b"))["leaf"]["face"], "b")

    def test_a_portal_that_names_another_leaf_is_counted_as_disagreeing(self):
        made = self.row(way_kind="door", door=door(), portal={"leaf": "stone", "space": "s"})
        self.assertIn({"field": "leaf", "lost": "stone", "by": "the portal's leaf (edge.portal)"}, made["disagree"])
        for same in ("timber", "plank"):
            self.assertNotIn("leaf", [lost["field"] for lost in self.row(way_kind="door", door=door(), portal={"leaf": same}).get("disagree", [])])

    def test_a_leafs_scale_is_the_doors_size(self):
        self.assertEqual(self.row(way_kind="door", door=door(size=1.5))["leaf"]["scale"], 1.5)
        self.assertEqual(self.row(way_kind="door", door={"leaf": "plank"})["leaf"]["scale"], 1.0)
        self.assertNotIn("scale", self.row()["leaf"])


class TheCoveringTheWordsName(MadeUpSides):
    def covering(self, look, leaf="boulder", called="boulder", **door_more):
        said = {("1", "east"): look}
        found = lambda step, rid, direction: {"kind": "door", "look": said.get((rid, direction), ""), "material": "rock", "said": "context"}
        with mock.patch.object(way_sides.doors, "door_read", found):
            return self.row(way_kind="door", door=door(leaf=leaf, material="rock", named=called, called=called, **door_more))["leaf"].get("covering")

    def test_a_boulder_the_read_words_cover_carries_what_covers_it(self):
        self.assertEqual(self.covering("a vine- and moss-covered round boulder"), ["moss", "vines"])
        self.assertEqual(self.covering("moss-covered rock"), ["moss"])
        self.assertEqual(self.covering("an ivy-grown boulder"), ["vines"])

    def test_the_door_own_name_counts_as_much_as_the_read_words(self):
        self.assertEqual(self.covering("", called="mossyrocks", leaf="heap"), ["moss"])

    def test_a_bare_boulder_or_a_leaf_that_is_no_boulder_carries_none(self):
        self.assertIsNone(self.covering("a round boulder"))
        self.assertIsNone(self.covering("a tunnel mouth under the brambles of the mound"))
        self.assertIsNone(self.covering("a vine- and moss-covered door", leaf="plank"))


class TheFinishTheWordsName(MadeUpSides):
    def models(self, a="", b="", stands="gate_hewn", secret=False):
        said = {("1", "east"): a, ("2", "west"): b}
        found = lambda step, rid, direction: {"kind": "door", "look": "", "material": said.get((rid, direction), ""), "said": "stated"}
        with mock.patch.object(way_sides.doors, "door_read", found):
            row = self.row(way_kind="door", doorway={"piece": "gate", "of": stands, "kit": "hall", "opening": dict(ARCH, width=4.0 if stands == "gate_hewn" else 2.5)},
                           kit_a=WEAR, kit_b=WEAR, door=door(leaf="pair", named="oakdoor", secret=secret), discovery={"secret": secret, "secret_a": secret, "secret_b": False})
        return [row["leaf"]["per_face"][face]["model"] for face in ("a", "b")]

    def test_a_metal_the_leaf_lists_finishes_it_on_both_faces_whichever_side_says_it(self):
        for said in ({"a": "tin"}, {"b": "tin"}):
            self.assertEqual([model["finish"] for model in self.models(**said)], [[0.5, 0.6, 0.7]] * 2, said)

    def test_the_first_side_that_names_a_listed_metal_wins(self):
        self.assertEqual(self.models(a="lead", b="tin")[0]["finish"], [0.2, 0.3, 0.4])
        self.assertEqual(self.models(a="gold", b="tin")[0]["finish"], [0.5, 0.6, 0.7])

    def test_a_metal_the_leaf_does_not_list_or_none_gives_no_finish(self):
        for said in ({}, {"a": "gold"}, {"a": "stone", "b": "wood"}, {"b": "tin and lead"}):
            for model in self.models(**said):
                self.assertNotIn("finish", model, said)

    def test_a_leaf_that_lists_no_finishes_takes_none(self):
        for model in self.models(a="tin", b="tin", stands="gate"):
            self.assertNotIn("finish", model)

    def test_a_secret_door_records_the_same_model_as_an_open_one(self):
        shown = self.models(a="tin")
        self.assertEqual([model["finish"] for model in shown], [[0.5, 0.6, 0.7]] * 2)
        self.assertEqual(self.models(a="tin", secret=True), shown)


class TheLeafFittedToTheOpening(MadeUpSides):
    def gated(self, opening, stands="gate", **more):
        return self.row(way_kind="door", doorway={"piece": "gate", "of": stands, "kit": "hall", "opening": opening}, kit_a=WEAR, kit_b=WEAR, **more)["leaf"]

    def test_a_gate_with_a_leaf_made_for_it_hangs_that_one_whatever_the_door_is_called(self):
        for named in ("", "oakdoor"):
            leaf = self.gated(dict(ARCH, width=4.0), stands="gate_hewn", door=door(leaf="pair", named=named))
            self.assertEqual((leaf["kind"], leaf.get("plain")), ("kit", None))
            for face in ("a", "b"):
                model = leaf["per_face"][face]["model"]
                self.assertEqual((model["file"], model["pair"], model["gate"]), ("res://assets/wallkits/hall/leaf-wide.glb", True, "gate_hewn"))

    def test_another_gate_of_the_same_kit_keeps_the_kits_leaf_and_names_no_gate(self):
        model = self.gated(ARCH, door=door(leaf="pair", named="oakdoor"))["per_face"]["a"]["model"]
        self.assertEqual(model["file"], "res://assets/wallkits/hall/leaf-oak.glb")
        self.assertNotIn("gate", model)

    def test_a_kit_leaf_whose_model_fits_keeps_its_model_on_every_face_in_single_precision(self):
        leaf = self.gated(SQUARE, door=door(leaf="kit"))
        self.assertEqual((leaf["kind"], leaf.get("plain")), ("kit", None))
        model = {"kit": "hall", "file": "res://assets/wallkits/hall/leaf.glb", "size": [1.10000002384186, 2.0, 0.25], "pair": False}
        self.assertEqual(leaf["per_face"], {"a": {"model": model}, "b": {"model": model}})
        self.assertEqual(leaf["opening"], SQUARE)

    def test_a_kit_leaf_out_of_shape_in_a_square_opening_is_a_plank(self):
        leaf = self.gated(dict(SQUARE, width=3.0), door=door(leaf="kit"))
        self.assertEqual(leaf["kind"], "plank")
        self.assertNotIn("per_face", leaf)

    def test_in_an_arch_a_leaf_without_a_fitting_model_is_the_plain_arched_leaf_with_no_seat_details(self):
        for hung in ("kit", "plank", "slab", "timber_gate"):
            leaf = self.gated(ARCH, door=door(leaf=hung))
            self.assertEqual((leaf["kind"], leaf["plain"], leaf["per_face"]), ("kit", True, {"a": {}, "b": {}}), hung)

    def test_the_doors_name_chooses_the_kits_named_leaf_and_a_pair_is_an_arched_leaf(self):
        leaf = self.gated(ARCH, door=door(leaf="pair", named="oakdoor"))
        self.assertEqual((leaf["kind"], leaf.get("plain")), ("kit", None))
        self.assertEqual(leaf["per_face"]["a"]["model"]["file"], "res://assets/wallkits/hall/leaf-oak.glb")
        self.assertTrue(leaf["per_face"]["a"]["model"]["pair"])

    def test_what_a_door_is_called_goes_before_its_name(self):
        leaf = self.gated(ARCH, door=door(leaf="kit", named="stone", called="oaken gate"))
        self.assertEqual(leaf["per_face"]["a"]["model"]["file"], "res://assets/wallkits/hall/leaf-oak.glb")

    def test_the_model_must_fit_on_every_face_the_leaf_may_hang_on(self):
        for a, b in ((WEAR, dict(WEAR, kit="bare")), (dict(WEAR, kit="bare"), WEAR)):
            leaf = self.row(way_kind="door", door=door(leaf="kit"), doorway={"piece": "gate", "opening": SQUARE}, kit_a=a, kit_b=b)["leaf"]
            self.assertEqual(leaf["kind"], "plank")

    def test_with_no_doorway_piece_the_form_is_chosen_for_a_square_cut_and_no_opening_is_kept(self):
        leaf = self.row(way_kind="door", door=door(leaf="kit"), kit_a=WEAR, kit_b=WEAR)["leaf"]
        self.assertEqual(leaf["kind"], "plank")
        self.assertNotIn("opening", leaf)

    def test_a_leaf_that_is_no_board_and_no_kit_leaf_keeps_its_kind_in_any_opening(self):
        for opening in (SQUARE, ARCH):
            self.assertEqual(self.gated(opening, door=door(leaf="boulder"))["kind"], "boulder")


class PlainArchedLeaves(MadeUpSides):
    PLAIN_KITS: ClassVar[dict] = dict(KITS, plain_leaves=[
        {"cave": True, "people": ["orc"], "materials": ["timber", ""], "file": "orc/leaf-arch", "size": [1.5, 2.5, 0.25], "pair": False},
        {"cave": True, "people": ["orc"], "materials": ["timber", ""], "file": "orc/leaf-square", "size": [1.5, 2.5, 0.25], "pair": False},
        {"cave": True, "materials": ["rock", "stone"], "file": "rock/slab-arch", "size": [2.5, 2.5, 0.5], "pair": False},
        {"cave": True, "materials": ["rock", "stone"], "file": "rock/slab-wide", "size": [4.4, 3.1, 1.0], "pair": False},
        {"materials": ["timber"], "file": "plank/arch", "size": [2.5, 2.5, 0.25], "pair": False},
    ], kits=dict(KITS["kits"],
                 arched_wood={"base": "worked", "leaf": "base", "files": {"wall": "arched_wood/wall", "gate": "arched_wood/gate"},
                              "own_leaf": {"file": "arched_wood/leaf", "size": [2.5, 2.5, 0.25], "pair": False}}))
    PLAIN_LEAVES: ClassVar[dict] = dict(LEAVES, **{
        "wallkits/orc/leaf-arch": {"width": 1.5, "height": 2.5, "shape": "arch", "depth": 0.25},
        "wallkits/orc/leaf-square": {"width": 1.5, "height": 2.5, "shape": "square", "depth": 0.25},
        "wallkits/rock/slab-arch": {"width": 2.5, "height": 2.5, "shape": "arch", "depth": 0.5},
        "wallkits/rock/slab-wide": {"width": 4.4, "height": 3.1, "shape": "arch", "depth": 1.0},
        "wallkits/plank/arch": {"width": 2.5, "height": 2.5, "shape": "arch", "depth": 0.25},
        "wallkits/arched_wood/leaf": {"width": 2.5, "height": 2.5, "shape": "arch", "depth": 0.25},
    })
    NARROW_ARCH: ClassVar[dict] = {"width": 1.5, "height": 2.5, "shape": "arch", "depth": 0.5}
    CAVE_WEAR: ClassVar[dict] = {"kit": "", "look": "", "family": "natural", "cause": "cave", "walls": ""}

    def setUp(self):
        super().setUp()
        for held in (mock.patch.object(wall_kits, "table", return_value=self.PLAIN_KITS),
                     mock.patch.object(doorway_openings, "document", return_value={"openings": {}, "leaves": self.PLAIN_LEAVES})):
            held.start()
            self.addCleanup(held.stop)
        self.step.people = types.SimpleNamespace(of=lambda rid: "")

    def test_orc_cave_takes_fitting_orc_leaf_and_refuses_square_in_arch(self):
        self.step.people = types.SimpleNamespace(of=lambda rid: "orc")
        leaf = self.row(way_kind="door", door=door(leaf="kit", material="timber"),
                        doorway={"piece": "gate", "file": "cavekit/gate", "opening": self.NARROW_ARCH},
                        kit_a=self.CAVE_WEAR, kit_b=self.CAVE_WEAR)["leaf"]
        self.assertEqual((leaf["kind"], leaf.get("plain")), ("kit", None))
        for f in ("a", "b"):
            self.assertEqual(leaf["per_face"][f]["model"]["file"], "res://assets/wallkits/orc/leaf-arch.glb")
            self.assertEqual(leaf["per_face"][f]["model"]["kit"], "")
        square_only = dict(self.PLAIN_KITS, plain_leaves=[self.PLAIN_KITS["plain_leaves"][1]])
        with mock.patch.object(wall_kits, "table", return_value=square_only):
            kept = self.row(way_kind="door", door=door(leaf="kit", material="timber"),
                            doorway={"piece": "gate", "file": "cavekit/gate", "opening": self.NARROW_ARCH},
                            kit_a=self.CAVE_WEAR, kit_b=self.CAVE_WEAR)["leaf"]
        self.assertEqual((kept["kind"], kept["plain"], kept["per_face"]), ("kit", True, {"a": {}, "b": {}}))

    def test_cave_rock_or_stone_takes_fitting_slab_and_stays_plain_when_distorted(self):
        for material in ("rock", "stone"):
            leaf = self.row(way_kind="door", door=door(leaf="kit", material=material),
                            doorway={"piece": "gate", "file": "cavekit/gate", "opening": ARCH},
                            kit_a=self.CAVE_WEAR, kit_b=self.CAVE_WEAR)["leaf"]
            self.assertEqual((leaf["kind"], leaf.get("plain")), ("kit", None), material)
            self.assertEqual(leaf["per_face"]["a"]["model"]["file"], "res://assets/wallkits/rock/slab-arch.glb")
        wide_only = dict(self.PLAIN_KITS, plain_leaves=[self.PLAIN_KITS["plain_leaves"][3]])
        with mock.patch.object(wall_kits, "table", return_value=wide_only):
            kept = self.row(way_kind="door", door=door(leaf="kit", material="rock"),
                            doorway={"piece": "gate", "file": "cavekit/gate", "opening": ARCH},
                            kit_a=self.CAVE_WEAR, kit_b=self.CAVE_WEAR)["leaf"]
        self.assertEqual((kept["kind"], kept["plain"], kept["per_face"]), ("kit", True, {"a": {}, "b": {}}))

    def test_timber_elsewhere_takes_plank_model_and_one_walled_face_fits_both(self):
        cave = self.row(way_kind="door", door=door(leaf="kit", material="timber"),
                        doorway={"piece": "gate", "file": "cavekit/gate", "opening": ARCH},
                        kit_a=self.CAVE_WEAR, kit_b=self.CAVE_WEAR)["leaf"]
        self.assertEqual((cave["kind"], cave.get("plain")), ("kit", None))
        self.assertEqual(cave["per_face"]["a"]["model"]["file"], "res://assets/wallkits/plank/arch.glb")
        self.assertEqual(cave["per_face"]["b"]["model"]["file"], "res://assets/wallkits/plank/arch.glb")
        walled = dict(WEAR, kit="arched_wood")
        one_face = self.row(way_kind="door", door=door(leaf="kit", material="timber"),
                            doorway={"piece": "gate", "opening": ARCH}, kit_a=walled, kit_b=dict(WEAR, kit=""))["leaf"]
        self.assertEqual((one_face["kind"], one_face.get("plain")), ("kit", None))
        for f in ("a", "b"):
            self.assertEqual(one_face["per_face"][f]["model"]["file"], "res://assets/wallkits/arched_wood/leaf.glb")

    def test_rock_door_never_takes_wooden_kit_leaf_and_unmatched_material_stays_plain(self):
        walled = dict(WEAR, kit="arched_wood")
        rock_out = self.row(way_kind="door", door=door(leaf="kit", material="rock"),
                            doorway={"piece": "gate", "opening": ARCH}, kit_a=walled, kit_b=dict(WEAR, kit=""))["leaf"]
        self.assertEqual((rock_out["kind"], rock_out["plain"], rock_out["per_face"]), ("kit", True, {"a": {}, "b": {}}))
        iron = self.row(way_kind="door", door=door(leaf="kit", material="iron"),
                        doorway={"piece": "gate", "file": "cavekit/gate", "opening": ARCH},
                        kit_a=self.CAVE_WEAR, kit_b=self.CAVE_WEAR)["leaf"]
        self.assertEqual((iron["kind"], iron["plain"], iron["per_face"]), ("kit", True, {"a": {}, "b": {}}))

    def test_an_arched_plain_door_carries_a_square_leaf_sized_by_its_model_for_the_shell(self):
        self.step.people = types.SimpleNamespace(of=lambda rid: "orc")

        def made(opening, material="timber"):
            return self.row(way_kind="door", door=door(leaf="kit", material=material),
                            doorway={"piece": "gate", "file": "cavekit/gate", "opening": opening},
                            kit_a=self.CAVE_WEAR, kit_b=self.CAVE_WEAR)
        got = made(self.NARROW_ARCH)["leaf"]
        square = got["square"]
        self.assertEqual(square["opening"], dict(self.NARROW_ARCH, shape="square", width=1.5))
        self.assertEqual(square["model"]["file"], "res://assets/wallkits/orc/leaf-square.glb")
        self.assertEqual(got["per_face"]["a"]["model"]["file"], "res://assets/wallkits/orc/leaf-arch.glb", "the arched answer stands")
        self.assertEqual(made(dict(self.NARROW_ARCH, height=3.0))["leaf"]["square"]["opening"]["width"], 1.8)
        self.assertNotIn("square", made(dict(self.NARROW_ARCH, height=2.3))["leaf"], "too low, so too narrow")
        self.assertNotIn("square", made(self.NARROW_ARCH, "iron")["leaf"], "no square model for the material")
        self.assertNotIn("square", made(dict(self.NARROW_ARCH, shape="square"))["leaf"])

    def test_hidden_door_stays_secret_and_covered_while_carrying_chosen_leaf(self):
        secret = {"secret": True, "secret_a": True, "secret_b": False, "covered_a": True, "covered_b": False}
        made = self.row(way_kind="hidden", door=door(leaf="kit", material="timber"),
                        doorway={"piece": "gate", "file": "cavekit/gate", "opening": ARCH},
                        discovery=secret, kit_a=self.CAVE_WEAR, kit_b=self.CAVE_WEAR)
        self.assertEqual((made["faces"]["a"]["secret"], made["faces"]["a"]["covered"]), (True, True))
        self.assertEqual(made["leaf"]["per_face"]["a"]["model"]["file"], "res://assets/wallkits/plank/arch.glb")


class SteppedHeads(MadeUpSides):
    STEPPED_KITS: ClassVar[dict] = dict(KITS, stepped_heads={"arched_in": {"areas": ["Moria"], "spaces": ["space:moria"]}}, plain_leaves=[
        {"materials": ["timber", ""], "file": "plank/door", "size": [1.1, 2.2, 0.25], "pair": False},
    ], kits=dict(KITS["kits"], dwarf={"base": "worked", "leaf": "stone", "files": {"wall": "dwarf/wall", "gate": "dwarf/gate"},
                                      "own_leaf": {"file": "dwarf/leaf", "size": [1.38, 2.69, 0.25], "pair": False}}))
    STEPPED_LEAVES: ClassVar[dict] = dict(LEAVES, **{"wallkits/dwarf/leaf": {"width": 1.38, "height": 2.69, "shape": "square", "depth": 0.25},
                                                     "wallkits/plank/door": {"width": 1.1, "height": 2.2, "shape": "square", "depth": 0.25}})
    NARROW: ClassVar[dict] = {"width": 1.5, "height": 3.05, "shape": "stepped", "depth": 0.9}
    WIDE: ClassVar[dict] = {"width": 2.8, "height": 3.45, "shape": "stepped", "depth": 1.1}

    def setUp(self):
        super().setUp()
        for held in (mock.patch.object(wall_kits, "table", return_value=self.STEPPED_KITS),
                     mock.patch.object(doorway_openings, "document", return_value={"openings": {}, "leaves": self.STEPPED_LEAVES})):
            held.start()
            self.addCleanup(held.stop)
        self.step.people = types.SimpleNamespace(of=lambda rid: "")

    def gated(self, opening, material="stone"):
        walled = dict(WEAR, kit="dwarf")
        return self.row(way_kind="door", door=door(leaf="kit", material=material),
                        doorway={"piece": "gate", "file": "dwarf/gate", "opening": opening}, kit_a=walled, kit_b=walled)

    def drawn(self, leaf):
        return {f: os.path.basename(seat.get("model", {}).get("file", "")) for f, seat in leaf["per_face"].items()}

    def test_a_narrow_stepped_head_takes_the_kits_square_stone_leaf_behind_it(self):
        made = self.gated(self.NARROW)
        self.assertEqual((made["opening"]["shape"], made["leaf"]["kind"], made["leaf"].get("plain")), ("stepped", "kit", None))
        self.assertEqual(self.drawn(made["leaf"]), {"a": "leaf.glb", "b": "leaf.glb"})

    def test_a_wide_stepped_head_no_leaf_model_fits_takes_the_wall_stone_or_planks(self):
        stone = self.gated(self.WIDE)["leaf"]
        self.assertEqual((stone["kind"], stone.get("plain")), ("slab", None))
        self.assertEqual(stone["per_face"]["a"]["slab"]["kit"], "dwarf")
        timber = self.gated(self.WIDE, "timber")["leaf"]
        self.assertEqual((timber["kind"], timber.get("plain")), ("plank", None))

    def test_a_timber_door_never_takes_the_stone_leaf(self):
        leaf = self.gated(self.NARROW, "timber")["leaf"]
        self.assertEqual((leaf["kind"], self.drawn(leaf)), ("kit", {"a": "door.glb", "b": "door.glb"}))

    def test_a_kept_place_hangs_its_stepped_head_as_an_arch_does(self):
        arched = self.gated(dict(self.NARROW, shape="arch"))
        self.step.catalogue.rooms["2"]["fields"]["area"] = ["Moria"]
        self.assertEqual(self.gated(self.NARROW), arched)
        self.step.catalogue.rooms["2"]["fields"]["area"] = [""]
        self.assertNotEqual(self.gated(self.NARROW), arched)
        self.step.layout.space_of = lambda rid: "space:moria"
        self.assertEqual(self.gated(self.NARROW)["opening"]["shape"], "arch")


class ShippedSteppedHeads(unittest.TestCase):
    def test_every_declared_piece_is_measured_stepped(self):
        for file in wall_kits.part("stepped_heads")["files"]:
            self.assertEqual(doorway_openings.of(file).get("shape"), doorway_openings.STEPPED, file)

    def test_the_dwarven_leaf_hangs_behind_the_narrow_head_and_not_across_the_wide_one(self):
        own = [wall_kits.leaf_of("dwarven_hall")]
        self.assertTrue(way_opening.fitted_leaf("kit", doorway_openings.of("house_parts/dwarven/gate"), own)["own"])
        self.assertFalse(way_opening.fitted_leaf("kit", doorway_openings.of("house_parts/dwarven/gate-wide"), own)["own"])


class WhatTheDrawerNeedsOfALeaf(MadeUpSides):
    rooms = {"1": {"cell": [0, 0, 0], "exits": {"east": "2"}}, "2": {"cell": [1, 0, 0], "exits": {"west": "1"}}}

    def leaf(self, **held):
        return self.row(way_kind="door", door=door(**held), kit_a=WEAR, kit_b=dict(WEAR, kit="bare", family="natural"))["leaf"]

    def test_a_furniture_door_names_its_piece(self):
        got = self.leaf(leaf="furniture", named="bookcase")["furniture"]
        self.assertEqual((got["piece"], sorted(got)), ("shelf", ["depth", "height", "lie", "piece", "width"]))

    def test_a_hanging_names_its_make(self):
        self.assertEqual(self.leaf(leaf="cloth", named="spiderweb")["cloth"], "web")

    def test_growth_carries_the_doors_growth(self):
        for kind in ("thicket", "branches", "growth"):
            got = self.leaf(leaf=kind, growth={"style": "thorn", "tall": 2.5, "thorny": True, "more": 1})
            self.assertEqual(got["growth"], {"style": "thorn", "tall": 2.5, "thorny": True})
        self.assertNotIn("growth", self.leaf(leaf="thicket"))
        self.assertNotIn("growth", self.leaf(leaf="plank", growth={"style": "thorn"}))

    def test_a_slab_is_cut_from_the_wall_of_the_face_it_hangs_on(self):
        self.assertEqual(self.leaf(leaf="slab")["per_face"], {"a": {"slab": {"kit": "hall", "family": "worked"}}, "b": {"slab": {"kit": "bare", "family": "natural"}}})

    def test_an_inlaid_door_is_pictured_where_its_room_or_the_room_it_leads_to_is_in_a_pictured_area(self):
        for kind in ("inlay", "rockdoor"):
            self.assertEqual(self.leaf(leaf=kind)["per_face"], {"a": {"pictured": False}, "b": {"pictured": False}})
        self.step.catalogue.rooms["2"]["fields"]["area"] = ["The Mines of Moria"]
        self.assertEqual(self.leaf(leaf="inlay")["per_face"], {"a": {"pictured": True}, "b": {"pictured": True}})
        self.step.catalogue.rooms["1"]["exits"] = {}
        self.assertEqual(self.leaf(leaf="inlay")["per_face"], {"a": {"pictured": False}, "b": {"pictured": True}})

    def test_a_slab_furniture_or_hanging_with_a_model_is_carved_as_it(self):
        for kind in ("slab", "furniture", "cloth"):
            self.assertEqual(self.leaf(leaf=kind, model="res://assets/doors/x.glb", named="statue")["carved"], {"file": "res://assets/doors/x.glb", "named": "statue"})
        self.assertNotIn("carved", self.leaf(leaf="plank", model="res://assets/doors/x.glb"))
        self.assertNotIn("carved", self.leaf(leaf="slab"))

    def test_a_carving_is_told_apart_from_the_model_over_a_slab(self):
        for kind in ("slab", "plank"):
            got = self.leaf(leaf=kind, carving="res://assets/doors/x.glb")
            self.assertEqual(got["carving"], "res://assets/doors/x.glb", kind)
            self.assertNotIn("carved", got, kind)
        self.assertNotIn("carving", self.leaf(leaf="plank"))


class TheFrame(MadeUpSides):
    def test_nothing_names_a_frame(self):
        self.assertEqual(self.row()["frame"], {"kind": "none", "file": "", "piece": ""})

    def test_each_thing_that_names_a_frame(self):
        self.assertEqual(self.row(doorway={"piece": "gate_open", "file": "wallkits/hall/gate"})["frame"], {"kind": "kit_gate", "file": "wallkits/hall/gate", "piece": "gate_open"})
        self.assertEqual(self.row(arch={"kind": "timber"})["frame"], {"kind": "arch", "file": "", "piece": "timber"})
        self.assertEqual(self.row(doorway_prop={"loose_arch": True, "kind": "ruin"})["frame"], {"kind": "arch", "file": "", "piece": "ruin"})
        self.assertEqual(self.row(portal={"entrance_model": "m.glb", "piece": "house", "space": "s"})["frame"], {"kind": "portal", "file": "m.glb", "piece": "house"})

    def test_a_gate_under_a_gate_tower_is_one_pair_of_leaves_at_their_own_size_in_the_towers_frame(self):
        from bake.edges import kit_face
        from bake.shared import gate_tower
        gate = edge(way_kind="door", door=door(leaf=gate_tower.LEAF))
        with mock.patch.object(gate_tower, "GATES", {"mume:9": "east"}):
            self.assertEqual(gate_tower.holder(gate, {"1": "mume:9"}), "1")
            self.assertEqual(gate_tower.holder(gate, {"1": "mm:1"}), "")
            self.assertEqual(gate_tower.holder(edge(way_kind="open"), {"1": "mume:9"}), "")
        made = {"doorway": kit_face.doorway(dict(gate, holds="1"))}
        row = self.row(way_kind="door", door=door(leaf=gate_tower.LEAF), **made)
        self.assertEqual((gate_tower.held_by(made), row["frame"]["room"]), ("1", "1"))
        leaf = LEAVES["wallkits/shared/timber-leaf"]
        self.assertEqual((row["frame"]["kind"], row["drawer"]), (gate_tower.KIND, "way_object"))
        self.assertEqual(row["leaf"]["size"], [2.0 * leaf["width"], leaf["height"]])
        self.assertEqual(made["doorway"]["opening"]["depth"], leaf["depth"])
        self.assertGreater(row["frame"]["passage"]["half"], 0.0)

    def test_a_palisades_gate_stands_between_towers_from_the_towns_named_gate_on(self):
        for ring, kind in ((0, "none"), (1, "none"), (2, "gate_towers"), (3, "gate_towers")):
            frame = self.row(way_kind="door", door=door(palisade=ring))["frame"]
            self.assertEqual(frame["kind"], kind, ring)
        self.assertEqual(self.row(way_kind="door", door=door(palisade=2))["frame"]["piece"], way_sides.GATE_TOWER_PIECE)

    def test_a_doorway_piece_that_is_no_gate_and_a_prop_that_is_no_loose_arch_name_none(self):
        self.assertEqual(self.row(doorway={"piece": "client"}, doorway_prop={"kind": "ruin"})["frame"]["kind"], "none")

    def test_the_first_named_is_the_frame_and_every_other_is_counted(self):
        made = self.row(way_kind="door", doorway={"piece": "gate", "file": "f"}, arch={"kind": "timber"}, door=door(palisade=3), portal={"space": "s"})
        self.assertEqual(made["frame"]["kind"], "kit_gate")
        self.assertEqual([lost["lost"] for lost in made["disagree"] if lost["field"] == "frame"], ["arch", "gate_towers", "portal"])
        self.assertNotIn("disagree", self.row(arch={"kind": "timber"}))


class TheOneDrawer(MadeUpSides):
    HOME = {"space": "space:home", "house_model": True}

    def test_a_plain_way_is_way_objects(self):
        self.assertEqual(self.row()["drawer"], "way_object")

    def test_a_portals_entrance_model_draws_the_way(self):
        self.assertEqual(self.row(portal={"entrance_model": "m.glb", "space": "space:inn"})["drawer"], "model:space:inn")

    def test_window_does_not_assign_a_door_to_an_unused_entrance_suggestion(self):
        portal = {"piece": "window", "look": "window", "space": "space:inn", "entrance_model": "inn"}
        self.assertEqual(self.row(door=door(), portal=portal)["drawer"], "way_object")
        self.assertEqual(self.row(portal=dict(portal, model="inn.glb"))["drawer"], "model:space:inn")
        self.piece("2").update(space="space:home", own_space=self.HOME)
        self.assertEqual(self.row(door=door(), portal=portal)["drawer"], "model:space:home")

    def shuts(self, frame=None):
        self.step.catalogue.exits_of("1")["east"]["flags"].append("DOOR")
        if frame:
            self.step.layout.frame_of = lambda rid: frame if rid == "2" else ""
        portal = {"model": "m.glb", "piece": "house", "space": "space:inn"}
        return self.row(way_kind="door", door=door(), portal=portal)

    def test_a_door_inside_one_frame_waits_for_the_models_measured_leaf(self):
        made = self.shuts()
        self.assertEqual((made["states"], made["drawer"], made["by"]["drawer"]), (["open", "closed"], "way_object", way_sides.MEASURED_LATER))

    def test_a_door_into_another_frame_is_the_models(self):
        self.assertEqual(self.shuts(frame="space:inn")["drawer"], "model:space:inn")

    def test_a_portals_model_draws_it_unless_its_piece_is_an_opening_set_into_the_land(self):
        self.assertEqual(self.row(portal={"model": "m.glb", "piece": "house", "space": "space:inn"})["drawer"], "model:space:inn")
        for piece in ("cut", "inset"):
            self.assertEqual(self.row(portal={"model": "m.glb", "piece": piece, "space": "space:inn"})["drawer"], "way_object", piece)

    def test_a_door_at_a_marker_is_way_objects_on_both_faces(self):
        self.step.catalogue.exits_of("1")["east"]["flags"].append("DOOR")
        self.step.layout.frame_of = lambda rid: "space:home" if rid == "2" else ""
        self.piece("2").update(space="space:home", own_space=self.HOME)
        for piece, model in (("waymark", ""), ("thicket", ""), ("thicket", "arch.glb")):
            portal = {"model": model, "piece": piece, "space": "space:home"}
            self.assertEqual(self.row(way_kind="door", door=door(), portal=portal)["drawer"], "way_object", (piece, model))
        self.assertEqual(self.row(way_kind="door", door=door(), portal={"piece": "house", "space": "space:home"})["drawer"], "model:space:home")

    def test_a_house_drawn_as_a_model_hangs_its_own_leaves_from_either_face(self):
        for rid in ("1", "2"):
            step = world_of(self.rooms)
            dict.__getitem__(step.layout.rooms, rid).update(space="space:home", own_space=self.HOME)
            self.assertEqual(way_sides.row(step, edge())["drawer"], "model:space:home", rid)

    def test_an_interior_door_between_two_rooms_of_a_house_model_is_way_objects(self):
        step = world_of(self.rooms)
        for rid in ("1", "2"):
            dict.__getitem__(step.layout.rooms, rid).update(space="space:home", own_space=self.HOME)
        self.assertEqual(way_sides.row(step, edge())["drawer"], "way_object")

    def test_a_space_that_is_no_house_model_and_the_world_draw_none(self):
        self.piece("1").update(space="space:home", own_space={"space": "space:home", "house_model": False})
        self.piece("2").update(own_space={"space": "", "house_model": True})
        self.assertEqual(self.row()["drawer"], "way_object")

    def test_a_legend_homes_model_house_has_its_own_door_under_no_growth(self):
        self.piece("2").update(space="space:home", own_space={"space": "space:home", "house_model": False})
        home = {"face": "b", "house": "model"}
        self.assertEqual(self.row(home=home, door=door())["drawer"], "model:space:home")
        self.assertEqual(self.row(home=home, door=door(leaf="thicket"))["drawer"], "way_object")
        self.assertEqual(self.row(home={"face": "b"}, door=door())["drawer"], "way_object")

    def test_a_kit_doorway_that_hangs_no_leaf_carries_its_own_doors(self):
        self.assertEqual(self.row(doorway={"piece": "gate", "kit": "bower"})["drawer"], "model:kit:bower")
        self.assertEqual(self.row(doorway={"piece": "gate", "kit": "hall"})["drawer"], "way_object")
        self.assertEqual(self.row(doorway={"piece": "client", "kit": "bower"})["drawer"], "way_object")

    def test_the_portals_model_goes_before_the_house_and_the_house_before_the_kit(self):
        self.piece("1").update(space="space:home", own_space=self.HOME)
        self.assertEqual(self.row(portal={"entrance_model": "m.glb", "space": "space:inn"}, doorway={"piece": "gate", "kit": "bower"})["drawer"], "model:space:inn")
        self.assertEqual(self.row(doorway={"piece": "gate", "kit": "bower"})["drawer"], "model:space:home")

    def test_every_field_names_its_source(self):
        self.assertEqual(sorted(self.row()["by"]), ["cover", "drawer", "frame", "kind", "leaf", "window"])


class TheFormALeafTakes(unittest.TestCase):
    def setUp(self):
        for held in (mock.patch.object(wall_kits, "table", lambda: KITS), mock.patch.object(doorway_openings, "document", lambda: {"openings": {}, "leaves": LEAVES})):
            held.start()
            self.addCleanup(held.stop)

    def test_a_model_fits_within_the_tolerance_of_its_own_shape_and_never_across_forms(self):
        self.assertTrue(way_opening.model_fits("wallkits/hall/leaf", False, True, SQUARE))
        self.assertTrue(way_opening.model_fits("wallkits/hall/leaf", False, True, dict(SQUARE, width=1.25)))
        self.assertFalse(way_opening.model_fits("wallkits/hall/leaf", False, True, dict(SQUARE, width=1.5)))
        self.assertFalse(way_opening.model_fits("wallkits/hall/leaf", False, True, dict(SQUARE, shape="arch")))
        self.assertFalse(way_opening.model_fits("wallkits/none", False, True, SQUARE))

    def test_two_leaves_hang_where_the_opening_is_nearer_two_wide(self):
        wide = dict(SQUARE, width=2.2)
        self.assertTrue(way_opening.model_fits("wallkits/hall/leaf", False, True, wide))
        self.assertFalse(way_opening.model_fits("wallkits/hall/leaf", False, False, wide))
        self.assertFalse(way_opening.model_fits("wallkits/hall/leaf", True, True, SQUARE))

    def test_bars_hang_only_in_an_arch(self):
        for bars in way_opening.BARS:
            self.assertEqual(way_opening.fitted_leaf(bars, ARCH, [])["kind"], bars)
            self.assertEqual(way_opening.fitted_leaf(bars, SQUARE, [])["kind"], "plank")

    def test_a_timber_gate_keeps_its_leaves_only_where_they_fit(self):
        self.assertEqual(way_opening.fitted_leaf("timber_gate", {"width": 3.0, "height": 3.0, "shape": "square"}, [])["kind"], "timber_gate")
        self.assertEqual(way_opening.fitted_leaf("timber_gate", {"width": 1.0, "height": 3.0, "shape": "square"}, [])["kind"], "plank")
        self.assertEqual(way_opening.fitted_leaf("timber_gate", ARCH, [])["kind"], "kit")

    def test_a_changed_form_says_why_and_a_kept_one_says_nothing(self):
        self.assertEqual(way_opening.fitted_leaf("plank", SQUARE, [])["why"], "")
        self.assertTrue(way_opening.fitted_leaf("plank", ARCH, [])["why"])


if __name__ == "__main__":
    unittest.main()
