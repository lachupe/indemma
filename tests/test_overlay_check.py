"""The overlay checks (bake/layout_py/overlay_check.py, OverlaySchema.patch_error/space_error as OverlayIO.read_file asks them) on
made-up entries: each check takes a value the game reads and refuses one it drops, and a layer with a refused entry stops the read
with the entry's reason."""
import json
import math
import os
import sys
import unittest
from typing import ClassVar

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.inputs import hall_outline, room_reading
from bake.layout_py import overlay_check as oc
from bake.layout_py import overlay_load
from bake.room_rules import wall_kits  # noqa: E402
from bake.room_rules.room_facts import world
from bake.shared import keys, mapxml, overlay_defaults, paths  # noqa: E402
from bake.side_pieces import side_kits  # noqa: E402

PROP = next(iter(world.prop_rules()["kinds"]))
PIECE = next(iter(oc.imported_pieces()))
WAY = next(iter(oc.way_shape.names("kinds")))
MODEL = next("res://" + os.path.relpath(os.path.join(folder, name), ROOT) for folder, _, names in os.walk(os.path.join(ROOT, "assets"))
             for name in names if name.endswith(".glb"))
DARK_RAIL = "rivendell_dark_rail"
EXACT = {"prop": PROP, "pieces": [PIECE], "anchor": "floor", "facing": 0.0, "height": 1.0, "tint": "none", "evidence": "seen", "at": [1.0, 2.0]}
ENVELOPE = {"place": "p", "preset": "cavern", "reach": 10.0, "edge": "dark", "origin": "hand", "evidence": "e"}

PATCH_VALUES = {
    "color": ("#a0b0c0", "#a0b0c"),
    "environment": ("interior", "inside"),
    "sky": ("open", "dark"),
    "looks_out": ({"side": "all", "sees": ["sea"]}, {"side": "all", "sees": []}),
    "masonry": ("hewn", "carved"),
    "way_stands": ({"east": {"stands": "the hut", "quote": "a hut", "opening": False}}, {"east": {"stands": "the hut"}}),
    "town_edge": ("town_wall", "moat"),
    "elven_roof": ("white_tile", "slate"),
    "roof_state": ("holed", "leaking"),
    "roof_side": ("west", "up"),
    "house_words": ({"from": "mume:1", "walls": "timber", "walls_quote": "q"}, {"from": "mume:1", "walls": "timber"}),
    "culture": ("hobbit", "goblin"),
    "road_style": ("paved", "tar"),
    "streets": ("cobbles", "grass"),
    "name": ("x", "  "),
    "text": ("", 1.0),
    "rise": (20.0, 20.5),
    "scale": (4.0, -0.1),
    "variant": (63.0, 64.0),
    "span": ([1.0, 2.0], [2.0, 1.0]),
    "names": (["a"], ["a", 1.0]),
    "flag": (True, 1.0),
    "filler": ({"band": 2.0, "keep": [0.5], "height": [1.0, 2.0]}, {"band": 6.0}),
    "land": ({"rock": "abc", "form": {"ridge": 1.0}}, {"form": {"ridge": 3.0}}),
    "props": ([PROP, {"prop": PROP, "at": [1.0, 1.0], "n": 2.0}], [{"prop": PROP, "at": [9.0, 0.0]}]),
    "hand_props": ([PROP, EXACT], [dict(EXACT, tint="#+12345")]),
    "baked_props": ([{"prop": PROP, "amount": "few", "faded": True, "few": True}], [{"prop": PROP, "faded": "yes"}]),
    "removals": (["baked:%s#0" % PROP], ["list:%s#0" % PROP]),
    "fingerprints": ({"reading:x#1": "ab"}, {"reading:x#1": ""}),
    "places": ({"baked:x#0": {"at": [1.0, 1.0]}, "exit:up": {"reach": 4.0}}, {"exit:up": {"reach": 10.0}}),
    "boundaries": ({"north": "hedge"}, {"up": "hedge"}),
    "trodden": ({"east": "dirt"}, {"east": "mud"}),
    "door_looks": ({"west": "inlay"}, {"west": "glass"}),
    "door_sizes": ({"west": 0.25}, {"west": 2.5}),
    "door_leaves": ({"south": "oak"}, {"south": " "}),
    "one_sided_doors": ({"north": "in"}, {"north": 1.0}),
    "doorway_kits": ({"north": "numenorean"}, {"up": "numenorean"}),
    "wall_kits_by_side": ({"north": "bree_stone_blind"}, {"up": "bree_stone_blind"}),
    "side_kinds": ({"north": {"kind": "fence", "gate": True, "seen": True}}, {"north": {"kind": "cliff", "gate": True}}),
    "ways": ({"up": WAY}, {"up": "no such way"}),
    "house_model": (MODEL, "res://nothing/here.glb"),
    "house_in_place": ({"icon": "hut", "with": "a"}, {"icon": "hut", "with": ""}),
    "built_floor": (None, {"origin": 1.0}),
    "way_models": ({"down": "x"}, {"down": ""}),
    "path_course": ({"north": "straight", "east": [[0.0, 1.0]]}, {}),
    "elevation": (-9.2, 9.3),
    "instance_grade": (3.0, 5.0),
    "climb": ({"rise": 1.0, "kind": "stairs", "lanes": 2.0}, {"rise": 0.1}),
    "position": ({"at": [1.0, 2.0, 3.0], "origin": "hand"}, {"at": [1.0, 2.0, 65.0]}),
    "local": ({"space": "s", "at": [1.0, 1.0]}, {"space": "s", "at": [1.0, 1.0], "keep": True}),
    "size": ({"cells": [0.25, 6.0], "in": "local"}, {"cells": [7.0, 1.0]}),
    "room_scale": (1.0, 0.0),
    "relief_scale": (0.7, 0.6),
    "waterfront": ({"kind": "pier", "water_sides": ["north"]}, {"kind": "pier", "water_sides": "north"}),
    "stands_on": ({"on": "tree"}, {"on": "cloud"}),
    "reading_kind": ({"kind": "dust", "amount": "few"}, {"kind": "dust", "amount": 1.0}),
    "mist": ({"density": 0.5, "sides": ["east"]}, {"density": 0.6}),
    "materials": ({"walls": "brick", "how": {"walls": "stated"}}, {"how": {"walls": "stated"}}),
    "waterfall": ({"side": "north", "corner": "east", "width": 4.0}, {"side": "north", "corner": "south"}),
    "envelope": (ENVELOPE, dict(ENVELOPE, reach=100.0)),
    "lamp": ({"kind": "torch", "from": "above"}, {"kind": "torch", "from": "inside"}),
    "water_pace": ({"pace": 1.0, "origin": "x"}, 5.0),
    "water_dry": ({"ground": "bed", "origin": "reading", "evidence": "x"}, {"ground": "marsh"}),
    "landmark": ({"family": "x", "slot": "edge_north"}, {"family": "x", "slot": "middle"}),
}

SPACE_VALUES = {
    "name": ("x", ""),
    "text": ("", 1.0),
    "family": ("old_keep", "Old"),
    "keys": (["mume:1", "mm:2", "3"], ["03"]),
    "key": ("7", "-7"),
    "rule": ("displaced", "moved"),
    "display": ("miniature", "portal"),
    "icon": ("auto", "castle"),
    "space_scale": (1.0, 1.5),
    "space_origin": ("pandora", "found"),
    "state": ("accepted", "maybe"),
    "terrain": ("CAVERN", "cavern"),
    "space_kind": ("dark tower", "castle"),
    "floor": ("cave", "hall"),
    "heights": ("stated", "free"),
    "layout": ("over", "under"),
    "space_ids": (["a"], [" "]),
    "model": ("built", "res://nothing/here.glb"),
    "below": ("seen", "gone"),
    "model_height": (1.0, 0.0),
    "model_scale": (3.0, 3.5),
    "model_shift": ([1.0, 2.0], [1.0]),
    "space_footing": ("cut", "dug"),
    "model_rim": (0.0, 1.5),
    "space_flag": (False, "yes"),
    "one_roof": ([["mume:1", "mume:2"]], [["mume:1"]]),
    "town_gate": ("great", "small"),
    "earthworks": ({"bank": {"line": [[0.0, 0.0], [1.0, 1.0]], "top": 2.0}, "storey": 1.0}, {"bank": {"line": [[0.0, 0.0]], "top": 2.0}}),
    "hillside": ({"storey": 0, "area": [0.0, 0.0, 2.0, 4.0], "lines": [{"x": 0.0, "points": [[0.0, 0.0], [4.0, 9.2]]}], "rooms": ["mume:1"],
                  "ramps": {"mume:2": [[0.0, 4.6], [1.0, 9.2]]}, "over": ["mume:3"], "evidence": "stated"},
                 {"storey": 0, "area": [0.0, 0.0, 2.0, 4.0], "lines": [{"x": 0.0, "points": [[4.0, 0.0], [0.0, 9.2]]}], "rooms": ["mume:1"],
                  "evidence": "stated"}),
    "wood_round": ({"clear": 1, "band": 4, "evidence": "quoted"}, {"clear": 2, "band": 4, "evidence": "quoted"}),
    "ring_course": ([{"parts": [{"kind": "stone", "points": [[0.0, 0.0], [0.0, 1.0], [1.0, 1.0], [1.0, 0.0], [0.0, 0.0]],
                                 "reason": "quoted"}], "towers": [{"at": [0.0, 0.0], "reason": "stated"}]}],
                    [{"parts": [{"kind": "stone", "points": [[0.0, 0.0]], "reason": "quoted"}]}]),
    "frame": ({"base": [1.0, 2.0, 0.0], "toward": [0.0, 1.0, 0.0]}, {"base": [1.5, 2.0, 0.0]}),
    "space_parent": ("p", 1.0),
    "space_number": (2.0, 2.5),
    "aliases": (["a"], ["a", ""]),
    "space_walls": ("dungeon", "stone"),
    "space_land": ("seat", "land"),
    "way": ("12 north", "12 inside"),
    "portals": ({"front": {"at": [1.0, 2.0], "icon": "gate", "sized": 4.0, "sink": 1.0, "size": [0.5, 0.25], "over_line": 4.0},
                 "4 up": {"look": "door"}},
                {"4 up": {"icon": "gate"}}),
}


class PatchChecks(unittest.TestCase):
    def test_only_vertical_exits_accept_a_width_and_run_in_metres(self):
        for direction in ("exit:up", "exit:down"):
            self.assertTrue(oc.valid_places({direction: {"at": [-2.35, 4.3], "facing": 180, "size": [2.2, 5.6]}}))
            for bad in ([2], [2, 3, 4], [0, 3], [3, -1], [1, 17], [True, 4], [2, "3"], "2x3", None):
                self.assertFalse(oc.valid_places({direction: {"size": bad}}), bad)
        self.assertFalse(oc.valid_places({"baked:x#0": {"size": [2, 3]}}))

    def test_a_front_stands_over_its_line_only_by_a_sized_front_and_a_real_distance(self):
        for said in ({"over_line": 4.0}, {"size": [0.5, 0.25], "over_line": 0.0}, {"size": [0.5, 0.25], "over_line": "4"}):
            self.assertFalse(oc.valid_portals({"front": said}), said)

    def test_a_lamp_may_have_its_own_colour_and_be_a_night_light(self):
        self.assertTrue(oc.valid_lamp({"kind": "lamp", "tint": "#7fd873", "night": True}))
        for wrong in ({"tint": "7fd873"}, {"tint": "#7fd8"}, {"tint": "#7fd87x"}, {"tint": 7}, {"night": "yes"}):
            self.assertFalse(oc.valid_lamp({"kind": "lamp", **wrong}), wrong)

    def test_a_dikes_landings_are_boxes(self):
        works = {"fosse": {"line": [[0.0, 0.0], [1.0, 1.0]], "depth": 2.0}}
        self.assertTrue(oc.valid_earthworks(dict(works, landings=[[0.0, 0.0, 0.5, 0.25]])))
        for wrong in ([0.0, 0.0, 0.5, 0.25], [[0.0, 0.0, 0.5]], [[0.5, 0.0, 0.0, 0.25]], {}):
            self.assertFalse(oc.valid_earthworks(dict(works, landings=wrong)), wrong)

    def test_every_patch_kind_takes_a_good_value_and_refuses_a_bad_one(self):
        self.assertEqual(set(PATCH_VALUES), set(oc.FIELDS.values()))
        for kind, (good, bad) in PATCH_VALUES.items():
            with self.subTest(kind=kind):
                self.assertTrue(oc.valid_value(kind, good), good)
                self.assertFalse(oc.valid_value(kind, bad), bad)

    def test_a_house_model_may_be_a_registered_standing_house_scene(self):
        standing = "res://src/runtime/houses/sentry_box.tscn"
        self.assertTrue(oc.valid_value("house_model", standing))
        self.assertFalse(oc.valid_value("house_model", "res://src/runtime/houses/sentry_box.gd"))
        self.assertFalse(oc.valid_value("house_model", "res://src/runtime/houses/unregistered.tscn"))
        self.assertFalse(oc.valid_value("house_model", "res://scenes/world.tscn"))

    def test_a_house_model_may_be_a_built_kit_design_and_no_other_json(self):
        built = sorted(f for f in os.listdir(os.path.join(ROOT, "data", "house_kit", "plain")) if f.startswith("ruin-"))
        self.assertTrue(built)
        for name in built:
            self.assertTrue(oc.valid_value("house_model", "res://data/house_kit/plain/" + name), name)
        for wrong in ("res://data/house_kit/plain/ruin-stone-old-9.9.front.json", "res://data/house_kit/plain/" + built[0].removesuffix(".json"),
                      "res://data/house_kit/plain/../standing.json", "res://data/house_kit/standing.json", "res://data/model_doors.json"):
            self.assertFalse(oc.valid_value("house_model", wrong), wrong)

    def test_a_railing_names_the_balustrade_it_is_made_as_and_nothing_else_does(self):
        for make in oc.RAIL_MAKES:
            self.assertTrue(oc.valid_value("side_kinds", {"east": {"kind": "railing", "make": make}}))
        for entry in ({"kind": "railing"}, {"kind": "railing", "make": "no such rail"}, {"kind": "railing", "make": 1.0},
                      {"kind": "fence", "make": oc.RAIL_MAKES[0]}):
            self.assertFalse(oc.valid_value("side_kinds", {"east": entry}), entry)

    def test_a_room_can_state_either_elven_covering(self):
        for covering in ("white_tile", "weathered_shingle"):
            self.assertTrue(oc.valid_value("elven_roof", covering))

    def test_a_hand_may_name_only_wall_balustrades_and_the_dedicated_ledge_and_platform_rails(self):
        rails = {row["rail"] for row in wall_kits.table()["kits"].values() if row.get("rail")}
        with open(os.path.join(ROOT, "tools/place_by_hand/lorien_guard_walls.json"), encoding="utf-8") as file:
            platforms = json.load(file)["rooms"]
        guards = {side["make"] for room in platforms for side in room["fields"].get("side_kinds", {}).values() if side["kind"] == "railing"}
        self.assertEqual(guards, {"lorien_rail", "lorien_screen"})
        self.assertEqual(set(oc.RAIL_MAKES), rails | guards | {DARK_RAIL, "rivendell_trellis"})
        self.assertLessEqual(set(oc.RAIL_MAKES), side_kits.RAILS)

    def test_a_waterfall_down_a_wall_names_its_side(self):
        self.assertTrue(oc.valid_waterfall({"side": "west", "partner": "wall"}))
        self.assertFalse(oc.valid_waterfall({"side": "", "partner": "wall"}))

    def test_wall_drop_is_a_single_height_above_the_foot(self):
        wall = {"side": "east", "partner": "wall", "behind": "opening", "drop": 6.1}
        self.assertTrue(oc.valid_waterfall(wall))
        for wrong in ({"drop": 0.0}, {"drop": 100.0}, {"hole": 2.0}, {"partner": "across"}):
            self.assertFalse(oc.valid_waterfall({**wall, **wrong}))

    def test_a_recessed_basin_is_beyond_a_wall_and_away_from_exits(self):
        wall = {"side": "east", "partner": "wall", "drop": 12.0, "basin": 8.0}
        self.assertTrue(oc.valid_waterfall(wall))
        for wrong in ({"basin": -1.0}, {"basin": 100.0}, {"behind": "opening"}, {"partner": "across"}):
            self.assertFalse(oc.valid_waterfall({**wall, **wrong}))

    def test_only_a_cascade_with_a_recessed_basin_can_drop_more_than_a_cell(self):
        upper = {"side": "east", "partner": "wall", "drop": 36.0, "basin": 9.0, "cascade": "gorge"}
        lower = {"side": "east", "partner": "wall", "drop": 6.0, "behind": "opening", "cascade": "gorge"}
        self.assertTrue(oc.valid_waterfall(upper))
        self.assertTrue(oc.valid_waterfall(lower))
        for wrong in ({"cascade": ""}, {"cascade": 1}, {"drop": 100.0}, {"partner": "across"}):
            self.assertFalse(oc.valid_waterfall({**upper, **wrong}))
        self.assertFalse(oc.valid_waterfall({k: v for k, v in upper.items() if k != "cascade"}))
        self.assertFalse(oc.valid_waterfall({**lower, "drop": 36.0}))
        self.assertFalse(oc.valid_waterfall({"partner": "wall", "side": "east", "hole": 1.5, "cascade": "gorge"}))

    def test_only_a_fall_down_a_wall_comes_out_of_a_hole(self):
        self.assertTrue(oc.valid_waterfall({"side": "west", "partner": "wall", "hole": 4.6}))
        for wrong in ({"partner": "across"}, {"partner": "wall", "hole": 0.2}, {"partner": "wall", "hole": 40.0}, {"partner": "wall", "hole": "high"}):
            self.assertFalse(oc.valid_waterfall({"side": "west", "hole": 4.6, **wrong}))

    def test_a_holes_height_is_said_only_of_a_hole(self):
        fall = {"side": "west", "partner": "wall", "hole": 4.6}
        self.assertTrue(oc.valid_waterfall({**fall, "hole_high": 6.5}))
        for wrong in (0.2, 40.0, "high"):
            self.assertFalse(oc.valid_waterfall({**fall, "hole_high": wrong}))
        self.assertFalse(oc.valid_waterfall({"side": "west", "partner": "wall", "hole_high": 2.0}))

    def test_a_hand_roof_may_say_it_is_unknown(self):
        self.assertTrue(oc.valid_value("roof_state", "unknown"))
        self.assertFalse(oc.valid_value("roof_state", ""))

    def test_an_unknown_kind_is_refused(self):
        self.assertFalse(oc.valid_value("weather", "rain"))

    def test_a_patch_names_its_first_fault(self):
        self.assertEqual(oc.patch_error({"note": "n", "sky": "open"}), "")
        self.assertEqual(oc.patch_error({"note": "n", "colour": "red"}), "Unknown field 'colour'")
        self.assertEqual(oc.patch_error({"sky": "dark"}), "Invalid value for 'sky'")

    def test_a_hand_list_says_which_line_is_wrong_and_why(self):
        self.assertEqual(oc.patch_error({"hand": [PROP, {"prop": "no such kind"}]}), "Invalid value for 'hand': hand line 1 is not a valid prop")
        self.assertEqual(oc.patch_error({"hand": [dict(EXACT, n=2.0)]}), "Invalid value for 'hand': hand line 0: an exact line is one item: no `n`")
        self.assertEqual(oc.hand_error([dict(EXACT, anchor="roof")]), 'hand line 0: anchor must be one of ["wall", "floor", "ceiling"]')
        self.assertEqual(oc.hand_error([dict(EXACT, pieces=[1.0])]), "hand line 0: piece 1.0 is not in data/props/imported_pieces.json")
        self.assertEqual(oc.hand_error([dict(EXACT, at=[9.0, 0.0])]), "hand line 0: `at` lies within 8 of the room's middle")
        wall = {key: value for key, value in EXACT.items() if key != "at"}
        wall.update(anchor="wall", side="north", along=0.5, off=17.0, up=1.0)
        self.assertEqual(oc.hand_error([wall]), "hand line 0: `off` is metres into the room, 0..16")

    def test_a_hand_prop_line_may_say_its_amount_word(self):
        for word in oc.AMOUNT_WORDS:
            self.assertEqual(oc.hand_error([{"prop": PROP, "origin": "hand", "amount": word}]), "", word)
        self.assertEqual(oc.hand_error([{"prop": PROP, "amount": "loads"}]), "hand line 0 is not a valid prop")
        self.assertEqual(oc.hand_error([dict(EXACT, amount="many")]), "hand line 0: `amount` is not a field of a floor line")

    def test_numbers_are_numbers_not_flags(self):
        self.assertFalse(oc.valid_value("scale", True))
        self.assertFalse(oc.valid_value("variant", False))

    def test_godot_text_rules(self):
        self.assertTrue(oc.valid_value("color", "abc"))
        self.assertFalse(oc.valid_value("color", "#abcde"))
        self.assertTrue(oc.envelope_fault(dict(ENVELOPE, glow={"color": "+12345"})) == "")
        self.assertFalse(oc.valid_room_key("+5"))
        self.assertFalse(oc.valid_room_key("99999999999999999999"))
        self.assertTrue(oc.valid_item_id("reading:x#+1"))
        self.assertFalse(oc.valid_item_id("spot: a"))


class SpaceChecks(unittest.TestCase):
    def test_every_space_kind_takes_a_good_value_and_refuses_a_bad_one(self):
        self.assertEqual(set(SPACE_VALUES), set(oc.SPACE_FIELDS.values()))
        for kind, (good, bad) in SPACE_VALUES.items():
            with self.subTest(kind=kind):
                self.assertTrue(oc.valid_space_value(kind, good), good)
                self.assertFalse(oc.valid_space_value(kind, bad), bad)

    def test_members_belong_to_a_rejection_only(self):
        self.assertEqual(oc.space_error({"state": "rejected", "members": ["1"]}), "")
        self.assertTrue(oc.space_error({"members": ["1"]}).startswith("'members' only lists"))

    def test_a_space_names_its_first_fault(self):
        self.assertEqual(oc.space_error({"name": "x", "walls": "dungeon"}), "")
        self.assertEqual(oc.space_error({"size": 2.0}), "Unknown field 'size'")
        self.assertEqual(oc.space_error({"model": "res://x.glb"}), "Invalid value for 'model': res://x.glb is not the res:// path of an existing .glb or shell plan")


class HillCourse(unittest.TestCase):
    COURSE: ClassVar = {"points": [[0.0, 0.0], [0.5, 1.0], [0.0, 2.0]], "width": 3.2, "stairs": [0.0]}

    def test_a_course_up_a_hill_names_its_points_width_and_stairs(self):
        for said in (self.COURSE, dict(self.COURSE, stairs=[]), {"points": self.COURSE["points"], "width": 2.0}, dict(self.COURSE, stairs=[0, 1])):
            self.assertTrue(oc.valid_path_course({"up": said, "east": "straight"}), said)

    def test_a_course_no_lane_can_follow_is_refused(self):
        for change in ({"points": [[0.0, 0.0]]}, {"points": [[0.0, 0.0], [0.0, float("nan")]]}, {"points": [[0.0, 0.0], [0.0, 0.0]]},
                       {"width": 0.5}, {"width": "wide"}, {"stairs": [2]}, {"stairs": [1, 0]}, {"stairs": [0.5]}, {"stairs": [-1]},
                       {"heights": [1.0]}):
            with self.subTest(change=change):
                self.assertFalse(oc.valid_path_course({"up": dict(self.COURSE, **change)}))
        for value in ({"down": self.COURSE}, {"up": "straight"}, {"up": [[0.0, 1.0]]}, {"north": self.COURSE}, {"up": {}}):
            with self.subTest(value=value):
                self.assertFalse(oc.valid_path_course(value))


class LayerRead(unittest.TestCase):
    def layer(self, **groups):
        candidate = {"schema": 4.0, "world": "mume", "terrain": {}, "regions": {}, "areas": {}, "rooms": {}, "spaces": {}}
        candidate.update(groups)
        return candidate

    def read(self, candidate):
        return overlay_load.read_file(candidate, "res://data/overlays/made_up.json", {}, [])

    def test_a_layer_of_valid_entries_is_read(self):
        read = self.read(self.layer(terrain={"FIELD": {"ground_color": "#808080"}}, regions={"r": {"boundaries": {"north": "hedge"}}},
                                    rooms={"1": {"path_course": {"east": "straight"}}}))
        self.assertEqual(read["rooms"]["1"], {"path_course": {"east": "straight"}})

    def test_a_refused_entry_stops_the_read_with_its_reason(self):
        for groups, said in (
                ({"rooms": {"1": {"path_course": {"east": "winding"}}}}, "Invalid value for 'path_course' in rooms/1 (res://data/overlays/made_up.json)"),
                ({"regions": {"r": {"colour": "red"}}}, "Unknown field 'colour' in regions/r (res://data/overlays/made_up.json)"),
                ({"terrain": {"SWAMP": {"note": "n"}}}, "Unknown terrain 'SWAMP' in res://data/overlays/made_up.json"),
                ({"spaces": {"s": {"name": "x", "walls": "stone"}}}, "Invalid value for 'walls' in spaces/s (res://data/overlays/made_up.json)")):
            with self.subTest(groups=groups):
                with self.assertRaises(overlay_load.OverlayError) as caught:
                    self.read(self.layer(**groups))
                self.assertEqual(str(caught.exception), said)



class RingCourseFault(unittest.TestCase):
    def test_the_one_validator_holds_the_ring_course_row(self):
        from bake.inputs import ring_course
        good = {"parts": [{"kind": "stone", "points": [[0.0, 0.0], [0.0, 1.0], [1.0, 1.0], [1.0, 0.0], [0.0, 0.0]], "reason": "quoted"}],
                "towers": []}
        self.assertEqual(ring_course.fault([good]), "")
        cliff = {"parts": [{"kind": "stone", "points": [[0.0, 1.0], [1.0, 1.0], [1.0, 0.0], [0.0, 0.0]], "reason": "quoted"},
                           {"kind": "open", "points": [[0.0, 0.0], [0.0, 1.0]], "reason": "quoted", "rise": 91.0}]}
        self.assertEqual(ring_course.fault([cliff]), "")
        self.assertTrue(oc.valid_space_value("ring_course", [good]))
        logs = {"kind": "palisade", "points": [[0.0, 0.0], [0.0, 1.0]], "reason": "quoted", "assembly": "log-gate", "beyond": "space:ruins"}
        fenced = {"parts": [cliff["parts"][0], logs]}
        self.assertEqual(ring_course.fault([fenced]), "")
        self.assertEqual([len(ring_course.segments_beyond(fenced, space)) for space in ("space:ruins", "space:town", "", None)], [1, 0, 0, 0])
        rects = {"near": (-0.5, 0.0, 0.5, 1.0), "inside": (0.5, 0.0, 1.5, 1.0), "past": (-0.5, 5.0, 0.5, 6.0), "far": (-2.5, 0.5, -1.5, 1.5)}
        self.assertEqual(ring_course.beside(ring_course.segments_beyond(fenced, "space:ruins")[0], rects), ["inside", "near"])
        for said, part in (("names no assembly", {k: v for k, v in logs.items() if k != "assembly"}), ("names no assembly", dict(logs, assembly="")),
                           ("beyond is no space", dict(logs, beyond="ruins")), ("only a palisade", dict(logs, kind="open")),
                           ("only a palisade", dict(logs, kind="stone")), ("a wall could have", {"kind": "open", "points": logs["points"], "reason": "r", "assembly": "log-gate"})):
            with self.subTest(said=said, part=part):
                self.assertIn(said, ring_course.fault([{"parts": [cliff["parts"][0], part]}]))
        bad = [
            ("not an object", []),
            ("key other than", {"parts": [], "other": 1}),
            ("parts is not", {}),
            ("no wall part", {"parts": [{"kind": "open", "points": [[0.0, 0.0], [1.0, 0.0]], "reason": "r"}]}),
            ("part is not", {"parts": [{"kind": "stone", "points": [[0.0, 0.0], [1.0, 0.0]], "reason": "r", "note": "x"}]}),
            ("not a height over 0", {"parts": [{"kind": "stone", "points": [[0.0, 0.0], [1.0, 0.0]], "reason": "r"},
                                               {"kind": "open", "points": [[1.0, 0.0], [0.0, 0.0]], "reason": "r", "rise": -1.0}]}),
            ("only an open side", {"parts": [{"kind": "stone", "points": [[0.0, 0.0], [1.0, 0.0]], "reason": "r", "rise": 9.0}]}),
            ("kind", {"parts": [{"kind": "stone", "points": [[0.0, 0.0], [0.0, 1.0], [1.0, 1.0], [1.0, 0.0], [0.0, 0.0]], "reason": "r"},
                                 {"kind": "wood", "points": [[0.0, 0.0], [1.0, 0.0]], "reason": "r"}]}),
            ("no reason", {"parts": [{"kind": "stone", "points": [[0.0, 0.0], [1.0, 0.0]], "reason": " "}]}),
            ("points is not", {"parts": [{"kind": "stone", "points": [[0.0, 0.0]], "reason": "r"}]}),
            ("points is not", {"parts": [{"kind": "stone", "points": [[float("nan"), 0.0], [1.0, 0.0]], "reason": "r"}]}),
            ("straight axis", {"parts": [{"kind": "stone", "points": [[0.0, 0.0], [1.0, 1.0], [0.0, 0.0]], "reason": "r"}]}),
            ("not chained", {"parts": [{"kind": "stone", "points": [[0.0, 0.0], [1.0, 0.0]], "reason": "r"},
                                       {"kind": "stone", "points": [[1.0, 1.0], [0.0, 1.0], [0.0, 0.0]], "reason": "r"}]}),
            ("tower at is not", {"parts": [{"kind": "stone", "points": [[0.0, 0.0], [0.0, 1.0], [1.0, 1.0], [1.0, 0.0], [0.0, 0.0]],
                                            "reason": "r"}], "towers": [{"at": [0.0], "reason": "r"}]}),
            ("tower has no reason", {"parts": [{"kind": "stone", "points": [[0.0, 0.0], [0.0, 1.0], [1.0, 1.0], [1.0, 0.0], [0.0, 0.0]],
                                                "reason": "r"}], "towers": [{"at": [0.0, 0.0], "reason": ""}]}),
        ]
        for said, value in bad:
            with self.subTest(said=said):
                self.assertIn(said, ring_course.fault([value]))
                self.assertFalse(oc.valid_space_value("ring_course", [value]))
        for value in (good, [], None):
            self.assertIn("not a list of courses", ring_course.fault(value))
        self.assertIn("no reason", ring_course.fault([good, bad[8][1]]), "every course of the list is held")

    def test_the_town_lies_on_the_right_of_the_walk_and_an_open_course_says_so(self):
        from bake.inputs import ring_course

        def course(points, **said):
            return dict({"parts": [{"kind": "stone", "points": points, "reason": "quoted"}]}, **said)
        square = [[0.0, 0.0], [0.0, 1.0], [1.0, 1.0], [1.0, 0.0], [0.0, 0.0]]
        self.assertEqual(ring_course.fault([course(square)]), "")
        self.assertIn("wrong way round", ring_course.fault([course(square[::-1])]))
        self.assertEqual(ring_course.fault([course(square[1:4], open=True)]), "")
        self.assertEqual(ring_course.fault([course(square[1:4][::-1], open=True)]), "", "an open course may bend out from its town")
        self.assertEqual(ring_course.fault([course([[0.0, 0.0], [3.0, 0.0]], open=True)]), "")
        self.assertIn("not chained", ring_course.fault([course(square[1:4])]))
        self.assertIn("said open and closes", ring_course.fault([course(square, open=True)]))
        for said in (False, 1, "yes"):
            self.assertIn("only as true", ring_course.fault([course(square, open=said)]))

    def test_a_way_through_an_assemblys_wall_names_it_from_the_town_side_only(self):
        from bake.inputs import ring_course
        courses = [{"open": True, "parts": [{"kind": "stone", "points": [[0.0, 1.0], [2.0, 1.0]], "reason": "r", "assembly": "log-gate"},
                                            {"kind": "stone", "points": [[2.0, 1.0], [2.0, 0.0]], "reason": "r"}]}]
        room, past = [1.0, 0.0, 1.0, 1.0], [1.0, 1.0, 1.0, 1.0]
        self.assertEqual([ring_course.assembly_at(courses, room, side) for side in ("north", "east", "south", "west")], ["log-gate", "", "", ""])
        self.assertEqual([ring_course.assembly_at(courses, past, side) for side in ("north", "east", "south", "west")], ["", "", "", ""])
        self.assertEqual(ring_course.assembly_at(None, room, "north"), "")


class HallGround(unittest.TestCase):
    CELL = 16.0
    ROW: ClassVar = {"rooms": ["1", "2", "3"], "isles": ["4"], "outline": [[3, 3, 1], [30, 3, 1], [30, 30, 1], [3, 30, 1]]}
    CELLS: ClassVar = {"1": (0, 0), "2": (1, 0), "3": (0, 1), "4": (1, 1)}

    def setUp(self):
        self.rects = {key: tuple(self.CELL * v for v in (x, y, x + 1, y + 1)) for key, (x, y) in self.CELLS.items()}
        self.hall = hall_outline.grounds({"hall": self.ROW}, self.rects)["1"]

    def fault(self, at, hall, anchor="floor"):
        return oc.patch_error({"hand": [{**EXACT, "anchor": anchor, "at": at, **({"drop": 1.0} if anchor == "ceiling" else {})}]}, hall)

    def test_a_thing_stands_anywhere_on_the_floor_of_its_rooms_hall(self):
        for at in ([0.0, 0.0], [12.6, 0.0], [21.0, -4.0], [0.0, 21.0]):
            for anchor in ("floor", "ceiling"):
                with self.subTest(at=at, anchor=anchor):
                    self.assertEqual(self.fault(at, self.hall, anchor), "")

    def test_a_thing_in_the_halls_rock_or_in_an_isle_is_refused_however_near_the_middle(self):
        for at in ([-6.0, 0.0], [0.0, -5.5], [22.5, 0.0], [0.0, 23.0], [16.0, 16.0], [60.0, 0.0]):
            with self.subTest(at=at):
                self.assertIn("inside its rock", self.fault(at, self.hall))

    def test_a_room_of_no_hall_keeps_its_own_cell(self):
        self.assertEqual(self.fault([-7.5, 7.5], None), "")
        self.assertIn("within 8", self.fault([12.6, 0.0], None))

    def test_a_hall_with_a_room_the_hand_does_not_lay_gives_no_ground(self):
        del self.rects["3"]
        self.assertEqual(hall_outline.grounds({"hall": self.ROW}, self.rects), {})

    def test_the_shipped_halls_lie_as_the_shell_digs_them(self):
        from bake.cave_shell import isles
        from tests.test_cave_hall_as_laid import laid, read
        pilot = read("data", "cave_shell_pilot.json")
        held = hall_outline.of_hand(ROOT, mapxml.default_map())
        server = {str(r.id): keys.room_key(r.id, r.server) for r in mapxml.rooms_of(mapxml.default_map())}
        rooms = 0
        for place in laid(pilot).values():
            for hall in place.isles:
                for key in hall.rooms:
                    x0, y0, x1, y1 = isles.rect(place.rooms[key])
                    line = [(x + (x0 + x1) / 2.0, y + (y0 + y1) / 2.0) for x, y in held[server[key]].line]
                    self.assertLess(max(math.dist(a, b) for a, b in zip(line, hall.outline, strict=True)), 1e-6)
                    rooms += 1
        self.assertEqual(rooms, len(held))
        self.assertGreater(rooms, 0)

    def test_an_entry_is_asked_with_the_ground_of_its_own_room(self):
        key, ground = next(iter(hall_outline.of_hand(ROOT, mapxml.default_map()).items()))
        far = max((x for x, _y in ground.line), key=abs) * 2.0
        row = {"hand": [{**EXACT, "at": [far, 0.0]}]}
        self.assertIn("inside its rock", oc.entry_error("rooms", key, row, "layer"))
        self.assertIn("within 8", oc.entry_error("rooms", "mume:0", row, "layer"))


class Shipped(unittest.TestCase):
    def test_the_layout_step_takes_every_row_of_the_shipped_layers(self):
        faults, read = [], 0
        for name in overlay_defaults.DEFAULTS:
            path = os.path.join(ROOT, name)
            if name.endswith("found.json") or not os.path.exists(path):
                continue
            with open(path, encoding="utf-8") as handle:
                layer = json.load(handle)
            for group in overlay_load.GROUPS:
                rows = layer.get(group) or {}
                read += len(rows)
                faults += [fault for key, row in rows.items() if (fault := oc.entry_error(group, key, row, path))]
        self.assertEqual(faults, [])
        self.assertGreater(read, 0)


class RoomKeys(unittest.TestCase):

    def faults(self, layer):
        resolve = {"mume:7": 1, "mm:2": 2}.get
        return [fault.split("'")[1] for fault in oc.key_faults(layer, overlay_defaults.HAND, {1, 2}, resolve)]

    def test_a_key_that_names_no_room_is_told_with_its_row(self):
        layer = {"rooms": {"mume:7": {}, "mm:2": {}, "mume:mume:7": {"note": "the row"}, "2": {}, "mmue:7": {}}}
        self.assertEqual(self.faults(layer), ["mume:mume:7", "2", "mmue:7"])
        self.assertIn("the row", oc.key_faults(layer, overlay_defaults.HAND, {1, 2}, {"mume:7": 1, "mm:2": 2}.get)[0])

    def test_keys_are_found_inside_the_rows(self):
        layer = {"spaces": {"s": {"rooms": ["mume:7", 2, "9", "mume:3c938016a8c6", "A Name"], "front": "mm:2 west",
                                  "gate_rooms": {"MUME: 7": []}, "way": "9:up|2:down"}}}
        self.assertEqual(self.faults(layer), ["9", "mume:3c938016a8c6", "MUME: 7"])

    def test_a_misspelled_prefix_is_told_wherever_it_stands(self):
        layer = {"facts": [{"a": "mmue:7", "b": "mume:7"}], "portals": {"mmm:7 west": {}}, "space": "small:12", "ways": "exit:up"}
        self.assertEqual(self.faults(layer), ["mmue:7", "mmm:7 west"])

    def test_every_room_key_of_the_shipped_data_names_a_room(self):
        mm = room_reading.load(paths.seed_dir())
        self.assertEqual(oc.shipped_key_faults(set(mm), keys.resolver(mm)), [])


if __name__ == "__main__":
    unittest.main()
