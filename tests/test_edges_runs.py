import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.edges import accents, kinds, runs  # noqa: E402
from bake.room_rules.side_records import boundary  # noqa: E402
from tests.test_edges_doors import OPEN_PAIR, PAIR, door, emitted, piece, way, world  # noqa: E402

CLASSES = ("rock", "hedge", "stone")
EAST = "1:east|2:west"
ONE_WAY = {"1": {"east": way(["2"])}, "2": {}}


def facts(step, key=EAST, face="runs_a"):
    return emitted(step)[key][face]["*"]["side"]


def wide(rooms, **more):
    step = world(rooms, [("1", "east", "2"), ("1", "east", "3")], **more)
    piece(step, "1").update(centre=[0.0, 0.0], size=[1.0, 2.0])
    piece(step, "2").update(centre=[1.0, -0.5], size=[1.0, 1.0])
    piece(step, "3").update(centre=[1.0, 0.5], size=[1.0, 1.0])
    return step


class TheRunsOfASide(unittest.TestCase):
    def test_each_stretch_with_other_rooms_across_is_a_run(self):
        got = runs.side_runs((0.0, 2.0), [("2", (0.0, 1.0)), ("3", (1.0, 2.0))])
        self.assertEqual([(run["from"], run["to"], run["rooms"]) for run in got], [(0.0, 1.0, ["2"]), (1.0, 2.0, ["3"])])

    def test_a_stretch_with_no_room_across_is_a_run_of_none(self):
        got = runs.side_runs((0.0, 3.0), [("2", (1.0, 2.0))])
        self.assertEqual([run["rooms"] for run in got], [[], ["2"], []])

    def test_the_runs_cover_the_side_end_to_end_without_a_gap(self):
        got = runs.side_runs((0.0, 3.0), [("2", (0.5, 1.5)), ("3", (1.0, 2.75))])
        self.assertEqual((got[0]["from"], got[-1]["to"]), (0.0, 3.0))
        self.assertTrue(all(before["to"] == after["from"] for before, after in zip(got, got[1:])))

    def test_a_cut_at_an_end_of_the_side_makes_no_sliver(self):
        got = runs.side_runs((0.0, 2.0), [("2", (0.00005, 1.99995))])
        self.assertEqual([run["rooms"] for run in got], [["2"]])

    def test_two_stretches_with_the_same_rooms_across_are_one_run(self):
        got = runs.side_runs((0.0, 2.0), [("2", (0.0, 2.0)), ("3", (0.0, 2.0)), ("2", (1.0, 1.0))])
        self.assertEqual(len(got), 1)

    def test_a_side_with_two_rooms_across_has_a_closure_for_each(self):
        got = emitted(wide({"1": {"east": way(["2"])}, "2": {"west": way(["1"])}, "3": {}}))["1:east|2:west"]["runs_a"]
        self.assertEqual(sorted(got), ["*", "2", "3"])
        self.assertTrue(got["2"]["way"]["opening"])
        self.assertNotIn("still", got["2"])
        self.assertFalse(got["3"]["still"]["opening"])

    def test_a_side_with_no_room_across_has_the_run_of_none(self):
        got = emitted(world(OPEN_PAIR, PAIR))["1:west|"]["runs_a"]
        self.assertEqual(sorted(got), ["", "*"])

    def test_a_way_up_has_no_runs(self):
        step = world({"1": {"up": way(["2"])}, "2": {"down": way(["1"])}})
        self.assertEqual(runs.segments(step, None, "1", "up"), {})

    def test_a_room_the_map_does_not_hold_has_no_runs(self):
        self.assertEqual(runs.segments(world(OPEN_PAIR, PAIR), None, "9", "east"), {})


class TheClosureOfARun(unittest.TestCase):
    def test_the_way_and_the_closure_without_it_are_both_written_where_they_differ(self):
        got = emitted(world(ONE_WAY, PAIR))[EAST]["runs_a"]["2"]
        self.assertTrue(got["way"]["opening"])
        self.assertFalse(got["still"]["opening"])

    def test_a_side_no_way_crosses_has_one_closure(self):
        got = emitted(world({"1": {}, "2": {}}, PAIR))[EAST]["runs_a"]["2"]
        self.assertNotIn("still", got)

    def test_a_way_that_comes_back_keeps_the_run_open_without_the_rooms_own(self):
        self.assertNotIn("still", emitted(world(OPEN_PAIR, PAIR))[EAST]["runs_a"]["2"])

    def test_a_run_is_closed_as_the_one_boundary_rule_says(self):
        step = world(ONE_WAY, PAIR)
        got = emitted(step)[EAST]["runs_a"]["2"]
        self.assertEqual(got["way"], boundary.boundary(step, "1", 2, across=["2"], own_way=True))
        self.assertEqual(got["still"], boundary.boundary(step, "1", 2, across=["2"], own_way=False))

    def test_a_secret_door_on_the_side_gives_it_an_unfound_closure(self):
        rooms = {"1": {"east": door(["2"], "panel", ["HIDDEN"])}, "2": {"west": door(["1"], "panel")}}
        got = emitted(world(rooms, PAIR))[EAST]
        self.assertIn("hidden", got["runs_a"]["*"])
        self.assertIn("hidden", got["runs_b"]["*"])

    def test_a_side_with_no_secret_door_has_none(self):
        rooms = {"1": {"east": door(["2"], "gate")}, "2": {"west": door(["1"], "gate")}}
        got = emitted(world(rooms, PAIR))[EAST]
        self.assertNotIn("hidden", got["runs_a"]["*"])


class ThePlaceOfABorder(unittest.TestCase):
    def test_the_terrain_names_the_place(self):
        for terrain, place in (("FOREST", "forest"), ("HILLS", "hills"), ("MOUNTAINS", "mountains"), ("SHALLOW", "swamp"),
                               ("WATER", "water"), ("BRUSH", "field"), ("ROAD", "field"), ("CITY", "town"), ("TUNNEL", "")):
            self.assertEqual(runs.place_of(world(OPEN_PAIR, PAIR, terrain=terrain), "1"), place, terrain)

    def test_a_field_whose_words_tell_of_ruins_is_ruins(self):
        step = world(OPEN_PAIR, PAIR, said={"1": "Crumbling walls stand in the grass."})
        self.assertEqual((runs.place_of(step, "1"), runs.place_of(step, "2")), ("ruins", "field"))

    def test_a_field_with_ruins_on_two_sides_is_ruins(self):
        ruin = "Rubble lies all about."
        beside = [("1", "east", "2"), ("1", "west", "3"), ("4", "east", "5")]
        step = world({"1": {}, "2": {}, "3": {}, "4": {}, "5": {}}, beside, said={"2": ruin, "3": ruin, "5": ruin})
        self.assertEqual((runs.place_of(step, "1"), runs.place_of(step, "4")), ("ruins", "field"))

    def test_a_wood_in_ruins_stays_a_wood(self):
        step = world(OPEN_PAIR, PAIR, said={"1": "Crumbling walls stand under the trees."}, terrain="FOREST")
        self.assertEqual(runs.place_of(step, "1"), "forest")

    def test_a_town_of_natural_rock_is_mountains(self):
        step = world(OPEN_PAIR, PAIR, terrain="CITY")
        with mock.patch.object(runs.p, "natural_city", lambda _w, rid: rid == "1"):
            self.assertEqual((runs.place_of(step, "1"), runs.place_of(step, "2")), ("mountains", "town"))


class TheAccentOfABorder(unittest.TestCase):
    def test_every_class_of_side_has_an_accent(self):
        for terrain in ("FIELD", "FOREST", "HILLS", "MOUNTAINS", "SHALLOW", "WATER", "CITY", "TUNNEL"):
            self.assertEqual(tuple(facts(world(OPEN_PAIR, PAIR, terrain=terrain))["accent"]), CLASSES, terrain)

    def test_a_place_without_accents_has_empty_ones(self):
        self.assertEqual(set(facts(world(OPEN_PAIR, PAIR, terrain="TUNNEL"))["accent"].values()), {""})

    def test_a_drop_in_the_mountains_is_a_lip(self):
        got = facts(world(OPEN_PAIR, PAIR, terrain="MOUNTAINS"))
        self.assertEqual((set(got["accent"].values()), set(got["lip"].values())), ({"rocks"}, {"lip"}))

    def test_a_wood_has_no_lip(self):
        got = facts(world(OPEN_PAIR, PAIR, terrain="FOREST"))
        self.assertEqual(set(got["accent"].values()), {"trees"})
        self.assertNotIn("lip", got)

    def test_the_rooms_words_name_the_accent_at_any_drop(self):
        got = facts(world(OPEN_PAIR, PAIR, said={"1": "A tall hedge borders the meadow."}, terrain="HILLS"))
        self.assertEqual(set(got["accent"].values()), {"hedge"})
        self.assertNotIn("lip", got)

    def test_a_stated_style_names_the_accent_of_its_class_alone(self):
        got = facts(world(OPEN_PAIR, PAIR, terrain="FOREST", hand={"1": {"side_kinds": {"east": {"kind": "cliff"}}}}))
        self.assertEqual(got["accent"], {"rock": "lip", "hedge": "trees", "stone": "trees"})
        self.assertEqual(got["style"], {"rock": {"kind": "cliff"}})

    def test_a_stated_style_is_read_from_the_face_across_too(self):
        got = facts(world(OPEN_PAIR, PAIR, terrain="FOREST", hand={"2": {"side_kinds": {"west": {"kind": "cliff"}}}}))
        self.assertEqual(got["accent"]["rock"], "lip")

    def test_a_style_keeps_no_evidence(self):
        got = facts(world(OPEN_PAIR, PAIR, hand={"1": {"side_kinds": {"east": {"kind": "cliff", "evidence": "the words"}}}}))
        self.assertEqual(got["style"]["rock"], {"kind": "cliff"})

    def test_a_town_fence_is_marked_on_the_style(self):
        fence = {"kind": "fence", "evidence": boundary.TOWN_FENCE_EVIDENCE}
        with mock.patch.object(runs.boundary, "side_style", lambda _w, _rid, _side, _rooms, kind, _land: dict(fence) if kind == "hedge" else {}):
            got = facts(world(OPEN_PAIR, PAIR))
        self.assertEqual(got["style"], {"hedge": {"kind": "fence", "town_fence": True}})

    def test_the_closure_and_the_border_facts_ask_one_accent_rule(self):
        step = world(OPEN_PAIR, PAIR, terrain="HILLS")
        key = accents.edge_key(step, "1", 2)
        for drop in (False, True):
            said = accents.accent_at(step, "1", 2, "rock", "hills", drop, key, ["2"])
            got = facts(step)
            self.assertEqual(said, got.get("lip", got["accent"])["rock"] if drop else got["accent"]["rock"])


class GrowthAndNamedWalls(unittest.TestCase):
    def test_brush_grows_on_every_class(self):
        self.assertEqual(facts(world(OPEN_PAIR, PAIR, terrain="BRUSH"))["growth"], list(CLASSES))

    def test_a_grown_style_grows_on_its_class_alone(self):
        got = facts(world(OPEN_PAIR, PAIR, hand={"1": {"side_kinds": {"east": {"kind": "thorns"}}}}))
        self.assertEqual(got["growth"], ["hedge"])

    def test_a_field_has_no_growth(self):
        self.assertNotIn("growth", facts(world(OPEN_PAIR, PAIR)))

    def test_a_wall_the_words_name_is_a_named_wall_on_every_class(self):
        got = facts(world(OPEN_PAIR, PAIR, said={"1": "A low stone wall runs beside the track."}, terrain="TUNNEL"))
        self.assertEqual((got["place"], got["named_wall"]), ("", list(CLASSES)))

    def test_a_wall_by_its_style_is_a_named_wall_of_its_class(self):
        got = facts(world(OPEN_PAIR, PAIR, hand={"1": {"side_kinds": {"east": {"kind": "ruin_wall"}}}}))
        self.assertEqual(got["named_wall"], ["rock"])

    def test_a_built_wall_is_no_accent_of_the_border(self):
        got = facts(world(OPEN_PAIR, PAIR, hand={"1": {"side_kinds": {"east": {"kind": "town_wall"}}}}))
        self.assertEqual(got["style"], {"stone": {"kind": "town_wall"}})
        self.assertNotIn("named_wall", got)

    def test_a_wall_the_place_alone_gives_is_not_named(self):
        with mock.patch.object(accents, "godot_hash", lambda _text: 0):
            got = facts(world(OPEN_PAIR, PAIR, terrain="HILLS"))
        self.assertEqual(set(got["accent"].values()), {"wall"})
        self.assertNotIn("named_wall", got)


class TheOpeningsThroughABorder(unittest.TestCase):
    def test_a_side_with_no_way_out_has_none(self):
        self.assertNotIn("openings", facts(world({"1": {}, "2": {}}, PAIR)))

    def test_a_placeless_side_has_none(self):
        self.assertNotIn("openings", facts(world(OPEN_PAIR, PAIR, terrain="TUNNEL")))

    def test_a_way_up_alone_gives_the_side_its_openings(self):
        rooms = {"1": {"up": way(["3"])}, "2": {}, "3": {"down": way(["1"])}}
        self.assertIn("openings", facts(world(rooms, PAIR)))

    def test_every_accent_and_lip_and_the_two_forced_barriers_have_an_opening(self):
        for terrain in ("FIELD", "FOREST", "HILLS", "MOUNTAINS", "SHALLOW"):
            got = facts(world(OPEN_PAIR, PAIR, terrain=terrain))
            wanted = set(got["accent"].values()) | set(got.get("lip", {}).values()) | {"cairns", "hedge"}
            self.assertEqual(set(got["openings"]), wanted, terrain)

    def test_a_plain_way_opens_each_barrier_in_its_own_manner(self):
        got = facts(world(OPEN_PAIR, PAIR, terrain="MOUNTAINS"))["openings"]
        self.assertEqual(got, {barrier: kinds.OF_ACCENT[barrier] for barrier in got})
        self.assertEqual((got["hedge"], got["cairns"], got["rocks"], got["lip"]), ("gate", "cleft", "cleft", "cleft"))

    def test_a_door_is_the_opening_of_every_barrier(self):
        rooms = {"1": {"east": door(["2"], "gate")}, "2": {"west": door(["1"], "gate")}}
        self.assertEqual(set(facts(world(rooms, PAIR))["openings"].values()), {"door"})

    def test_a_covered_secret_door_is_a_hidden_opening(self):
        rooms = {"1": {"east": door(["2"], "boulder", ["HIDDEN"])}, "2": {"west": door(["1"], "boulder", ["HIDDEN"])}}
        self.assertEqual(set(facts(world(rooms, PAIR, terrain="HILLS"))["openings"].values()), {"hidden"})

    def test_a_way_between_land_and_water_is_open(self):
        got = facts(world(OPEN_PAIR, PAIR, terrain={"1": "FIELD", "2": "WATER"}))
        self.assertEqual(set(got["openings"].values()), {"open"})

    def test_a_doorway_prop_on_either_face_makes_the_opening_an_arch(self):
        for room, at in (("1", "east"), ("2", "west")):
            got = facts(world(OPEN_PAIR, PAIR, hand={room: {"hand": ["archway:stone@" + at]}}))
            self.assertEqual(set(got["openings"].values()), {"arch"}, room)

    def test_a_way_into_a_space_is_a_portal_whatever_the_barrier(self):
        step = world({"1": {"east": door(["2"], "gate")}, "2": {"west": door(["1"], "gate")}}, PAIR)
        with mock.patch.object(step, "portal_way", lambda rid, side: True):
            got = runs.side_facts(step, "1", 2, ["2"], accents.edge_key(step, "1", 2), "door")
        self.assertEqual(set(got["openings"].values()), {"portal"})

    def test_a_portal_comes_before_a_door_and_a_door_before_open_water(self):
        self.assertEqual(kinds.way_kind_of("hedge", True, "door", True, True), "portal")
        self.assertEqual(kinds.way_kind_of("hedge", True, "door", False, True), "door")
        self.assertEqual(kinds.way_kind_of("hedge", True, "", False, True), "arch")
        self.assertEqual(kinds.way_kind_of("hedge", True, "", False, False), "open")


if __name__ == "__main__":
    unittest.main()
