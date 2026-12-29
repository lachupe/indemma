import os
import sys
import unittest
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
import itertools

from bake.edges import frames  # noqa: E402
from bake.room_rules import wall_packs  # noqa: E402
from bake.room_rules.room_facts import presentation, water  # noqa: E402
from bake.room_rules.side_records import boundary, door_models  # noqa: E402
from tests.test_edges_doors import piece, way, world  # noqa: E402

CAVE = "space:cave"
GATES = {"plain": "town", "cultures": {"hill": "hillfolk"}, "named": {"bronze": "bronze"},
         "models": {"town": {"path": "res://assets/made-up/town.glb", "width": 5.0, "depth": 2.0, "height": 4.0, "name": "Town"},
                    "hillfolk": {"path": "res://assets/made-up/hill.glb", "width": 6.0, "depth": 1.0, "height": 3.0, "name": "Hill"},
                    "bronze": {"path": "res://assets/made-up/bronze.glb", "width": 7.0, "depth": 1.5, "height": 3.5, "name": "Bronze"}}}


def framed(rooms, inside, beside=(), said=None, terrain="FIELD", space=None, hand=None):
    step = world(rooms, beside, said=said, terrain=terrain, hand=hand)
    for rid in inside:
        piece(step, rid).update(frame=CAVE, space=CAVE)
    record = {"space": CAVE, "display": "instance", "has_display": True, "icon": "", "family": "enclosed", "members": list(inside), "front": "",
              "claimed": [], "has_claimed": False, "front_way": {"room": "", "to": "", "dir": ""}, "footprints": []}
    record.update(space or {})
    step.layout.spaces = {CAVE: record}
    return step


def lone(terrain="FIELD", said=None, name="", space=None, hand=None):
    step = framed({"1": {}}, ["1"], terrain=terrain, said={"1": said} if said else None, space=space, hand=hand)
    step.catalogue.rooms["1"]["name"] = name
    return step


def row(step, rid="1"):
    return frames.frames(step)[CAVE]["rooms"][rid]


class WhichRoomsAFrameHolds(unittest.TestCase):
    def test_a_room_of_the_world_is_in_no_frame(self):
        self.assertEqual(frames.frames(world({"1": {}})), {})

    def test_a_frame_holds_its_rooms_and_no_other(self):
        step = framed({"1": {}, "2": {}}, ["2"])
        self.assertEqual(list(frames.frames(step)[CAVE]["rooms"]), ["2"])

    def test_the_frames_kind_is_its_spaces_display(self):
        self.assertEqual(frames.frames(lone(space={"display": "hidden"}))[CAVE]["kind"], "hidden")

    def test_a_space_that_states_no_display_is_entered_as_a_portal(self):
        self.assertEqual(frames.frames(lone(space={"display": "", "has_display": False}))[CAVE]["kind"], "portal")

    def test_a_ships_frame_is_a_vessel_and_no_other_is(self):
        self.assertTrue(frames.frames(lone(space={"icon": "ship"}))[CAVE]["vessel"])
        self.assertNotIn("vessel", frames.frames(lone(space={"icon": "cave"}))[CAVE])


class WhereARoomIsDrawn(unittest.TestCase):
    def test_the_row_starts_with_the_rectangles_west_and_south_edge_and_its_size(self):
        step = lone()
        piece(step, "1").update(centre=[10.25, -4.0], size=[2.5, 1.0], cell=[10, -4, 2], floor=0.37449, scale=0.8)
        self.assertEqual(row(step)[:7], [9.0, -4.5, 2.5, 1.0, 2, 0.374, 0.8])

    def test_a_room_with_no_rectangle_of_its_own_is_its_cell(self):
        step = lone()
        piece(step, "1").update(centre=[3.0, 7.0], cell=[3, 7, 0])
        self.assertEqual(row(step)[:5], [2.5, 6.5, 1.0, 1.0, 0])

    def test_the_row_carries_the_rooms_sky_and_terrain(self):
        got = row(lone(terrain="CAVERN"))
        self.assertEqual(got[9], "CAVERN")
        self.assertEqual(got[8], "underground")


class TheWallOfASide(unittest.TestCase):
    def walls(self, kind, indoor=False, cave="", kits=("worked",), aloft=False, ring=False, masonry=None):
        step = lone()
        if masonry:
            step.overlay.data["rooms"]["1"] = {"masonry": masonry}
        with mock.patch.object(boundary, "boundary", lambda w, rid, side, land: {"kind": kind}), \
                mock.patch.object(presentation, "is_indoor", lambda w, rid: indoor), \
                mock.patch.object(presentation, "cave_masonry", lambda w, rid, side: cave), \
                mock.patch.object(presentation, "stands_aloft", lambda w, rid: aloft), \
                mock.patch.object(boundary, "palisade_ring", lambda w, rid, side: ring and side == 1), \
                mock.patch.object(wall_packs, "available", lambda family: family in kits):
            return row(step)[7]

    def test_an_open_side_is_the_lands_course(self):
        self.assertEqual(self.walls("none"), "----")

    def test_an_open_side_of_a_cave_room_is_the_lands_course(self):
        self.assertEqual(self.walls("none", cave="natural", kits=("natural",)), "----")

    def test_a_stone_side_is_the_kits_where_the_rooms_masonry_has_a_kit(self):
        self.assertEqual(self.walls("stone", masonry="worked"), "kkkk")

    def test_a_stone_side_with_no_kit_for_its_masonry_is_the_lands_course(self):
        self.assertEqual(self.walls("stone", masonry="worked", kits=()), "----")

    def test_rock_is_the_kits_only_indoors(self):
        self.assertEqual(self.walls("rock", indoor=True, masonry="worked"), "kkkk")
        self.assertEqual(self.walls("rock", indoor=False, masonry="worked"), "----")

    def test_a_cave_family_is_the_kits_where_it_has_a_kit(self):
        self.assertEqual(self.walls("rock", cave="natural", kits=("natural",)), "kkkk")
        self.assertEqual(self.walls("rock", cave="natural", kits=("worked",), indoor=True, masonry="worked"), "----")

    def test_a_hedge_or_fence_is_the_lands_course(self):
        self.assertEqual(self.walls("hedge", indoor=True, masonry="worked"), "----")

    def test_a_palisade_rings_side_is_the_rings(self):
        self.assertEqual(self.walls("stone", masonry="worked", ring=True), "krkk")

    def test_a_room_up_a_tree_has_the_canopy_on_every_side(self):
        self.assertEqual(self.walls("stone", masonry="worked", ring=True, aloft=True), "aaaa")


class TheWaterOfARow(unittest.TestCase):
    def kind(self, terrain, name="", said=None):
        return row(lone(terrain=terrain, name=name, said=said))[10]

    def test_a_room_that_is_not_water_has_none(self):
        self.assertEqual(self.kind("FIELD", name="By the Lake", said="The sea."), "")

    def test_rapids_are_a_river_whatever_the_words(self):
        self.assertEqual(self.kind("RAPIDS", name="The Sea"), "river")

    def test_a_ponds_word_in_the_name_is_a_lake(self):
        self.assertEqual(self.kind("WATER", name="A Still Pool", said="The river runs to the sea."), "lake")

    def test_an_inland_waters_name_is_a_river(self):
        self.assertEqual(self.kind("WATER", name="The Ford", said="Waves of the sea."), "river")

    def test_the_seas_words_are_the_sea(self):
        self.assertEqual(self.kind("WATER", name="Open Water", said="The sea stretches to the horizon."), "sea")

    def test_inland_words_come_before_the_seas(self):
        self.assertEqual(self.kind("WATER", name="Open Water", said="The river meets the sea here."), "river")

    def test_inland_words_with_a_ponds_word_are_a_lake(self):
        self.assertEqual(self.kind("WATER", name="Open Water", said="The river fills a pool here."), "lake")

    def test_still_water_with_no_words_is_a_lake(self):
        self.assertEqual(self.kind("WATER", name="Wet", said="It is wet."), "lake")

    def stated(self, terrain, ground):
        made = row(lone(terrain=terrain, name="A Pond", hand={"1": {"water_dry": {"ground": ground}}}))
        return made[9], made[10]

    def test_a_room_stated_wet_is_water_in_its_frame(self):
        self.assertEqual(self.stated("FIELD", "water"), ("WATER", "lake"))

    def test_a_room_stated_dry_keeps_the_maps_terrain_in_its_frame(self):
        self.assertEqual(self.stated("WATER", "rock"), ("WATER", "lake"))


class TheWorldWaterAFrameRoomOpensOn(unittest.TestCase):
    def opened(self, terrain, inside=("1",)):
        rooms = {"1": {"north": way(["2"]), "east": way(["4", "3"])}, "2": {}, "3": {}, "4": {}}
        return row(framed(rooms, list(inside), terrain=terrain))[11]

    def test_the_first_way_with_a_world_room_of_water_names_it(self):
        self.assertEqual(self.opened({"1": "WATER", "2": "WATER", "3": "WATER", "4": "WATER"}), "north:2")

    def test_the_lowest_room_of_that_way_is_named(self):
        self.assertEqual(self.opened({"1": "WATER", "2": "FIELD", "3": "UNDERWATER", "4": "WATER"}), "east:3")

    def test_a_room_of_a_frame_is_no_world_water(self):
        self.assertEqual(self.opened({"1": "WATER", "2": "WATER", "3": "FIELD", "4": "FIELD"}, inside=("1", "2")), "")

    def test_a_room_that_is_not_water_opens_on_none(self):
        self.assertEqual(self.opened({"1": "FIELD", "2": "WATER", "3": "WATER", "4": "WATER"}), "")


class TheFacesAWayInModelStandsOn(unittest.TestCase):
    def test_a_model_portal_on_a_side_is_named_and_the_list_is_sorted(self):
        step = framed({"1": {}, "2": {}}, ["1", "2"])
        piece(step, "2")["portals"] = [{"dir": "west", "look": "model"}]
        piece(step, "1")["portals"] = [{"dir": "south", "look": "model"}, {"dir": "north", "look": "model"}]
        self.assertEqual(frames.frames(step)[CAVE]["models"], ["1:north", "1:south", "2:west"])

    def test_a_portal_of_another_look_or_up_or_down_is_not(self):
        step = lone()
        piece(step, "1")["portals"] = [{"dir": "west", "look": "door"}, {"dir": "up", "look": "model"}]
        self.assertEqual(frames.frames(step)[CAVE]["models"], [])


class TheFrontOfAFrame(unittest.TestCase):
    def front(self, way_in, exits=None):
        step = framed({"1": {}, "2": exits or {}}, ["1"], space={"front_way": way_in})
        return frames.frames(step)[CAVE].get("front")

    def test_a_front_way_that_leads_into_the_space_is_in(self):
        self.assertEqual(self.front({"room": "2", "to": "1", "dir": "east"}, {"east": way(["1"])}), {"room": "2", "dir": "east", "in": True})

    def test_a_front_across_a_way_out_only_is_not_in(self):
        self.assertEqual(self.front({"room": "2", "to": "1", "dir": "east"}), {"room": "2", "dir": "east", "in": False})

    def test_a_space_with_no_front_way_has_no_front(self):
        self.assertIsNone(self.front({"room": "", "to": "", "dir": ""}))

    def test_a_front_way_from_a_room_off_the_map_is_no_front(self):
        self.assertIsNone(self.front({"room": "99", "to": "1", "dir": "east"}))


class TheRingInsideAFrame(unittest.TestCase):
    def ringed(self, space=None, palisaded=True, culture="", said=None):
        rooms = {"1": {}, "2": {}, "3": {}, "9": {"south": way(["2"])}}
        base = {"front_way": {"room": "9", "to": "2", "dir": "south"}, "members": ["1", "2", "3"]}
        base.update(space or {})
        step = framed(rooms, ["1", "2", "3"], said=said, space=base)
        piece(step, "1").update(centre=[10.0, 5.0], cell=[10, 5, 0], floor=0.5)
        piece(step, "2").update(centre=[11.0, 5.0], cell=[11, 5, 0], floor=0.25)
        piece(step, "3").update(centre=[30.0, 9.0], cell=[30, 9, 1], authored_storey=1, floor=0.75)
        patches = [mock.patch.object(door_models, "palisaded", lambda w, record: palisaded),
                   mock.patch.object(door_models, "settlement_culture", lambda w, record: culture),
                   mock.patch.object(door_models, "exists", lambda path, project=None: True),
                   mock.patch.object(door_models.wall_kits, "ring_gates", lambda: GATES)]
        for patch in patches:
            patch.start()
            self.addCleanup(patch.stop)
        return frames.frames(step)[CAVE].get("rings", [])

    def test_a_palisaded_instance_has_a_ring_a_storey_round_its_rooms(self):
        rings = self.ringed()
        self.assertEqual([ring["storey"] for ring in rings], [0, 1])
        self.assertEqual(rings[0]["rect"], [9.0, 4.0, 3.0, 2.0])
        self.assertEqual(rings[1]["rect"], [29.0, 8.0, 2.0, 2.0])

    def test_the_gate_is_on_the_side_the_front_way_comes_in_on_at_the_room_it_comes_into(self):
        ring = self.ringed()[0]
        self.assertEqual((ring["gate"], ring["at"], ring["key"]), ("north", [11.0, 5.0], "ring:space:cave/2#0"))

    def test_a_front_way_from_above_or_below_gives_no_gate_and_the_ring_is_keyed_by_its_first_room(self):
        ring = self.ringed(space={"front_way": {"room": "9", "to": "2", "dir": "down"}})[0]
        self.assertEqual((ring["gate"], ring["at"], ring["key"]), ("", [0.0, 0.0], "ring:space:cave/1#0"))

    def test_a_front_way_into_a_room_off_the_map_gives_no_gate(self):
        ring = self.ringed(space={"front_way": {"room": "9", "to": "77", "dir": "south"}})[0]
        self.assertEqual((ring["gate"], ring["key"]), ("", "ring:space:cave/1#0"))

    def test_the_rings_floor_is_the_lowest_floor_of_its_storeys_rooms(self):
        self.assertEqual([ring["floor"] for ring in self.ringed()], [0.25, 0.75])

    def test_a_cell_a_nested_space_takes_on_the_storey_widens_the_ring(self):
        rings = self.ringed(space={"footprints": [[13, 5, 0], [40, 9, 3]]})
        self.assertEqual(rings[0]["rect"], [9.0, 4.0, 5.0, 2.0])
        self.assertEqual(rings[1]["rect"], [29.0, 8.0, 2.0, 2.0])

    def test_a_cave_below_a_camp_and_a_perch_above_it_get_no_ring(self):
        rooms = {"1": {}, "2": {"up": way(["3"])}, "3": {"down": way(["2"])}, "4": {}}
        step = framed(rooms, ["1", "2", "3", "4"], terrain={"4": "CAVERN"})
        for rid, storey in (("1", 0), ("2", 0), ("3", 1), ("4", -1)):
            piece(step, rid).update(authored_storey=storey)
        with mock.patch.object(boundary, "palisaded_space", return_value=True):
            self.assertEqual([bool(boundary.ring_inside(step, CAVE, storey)) for storey in (-1, 0, 1)], [False, True, False])

    def test_a_space_that_is_not_palisaded_has_no_ring(self):
        self.assertEqual(self.ringed(palisaded=False), [])

    def test_a_miniature_has_no_ring_inside_and_nor_has_a_hidden_place(self):
        self.assertEqual(self.ringed(space={"display": "miniature"}), [])
        self.assertEqual(self.ringed(space={"display": "hidden"}), [])

    def test_a_space_of_another_family_has_no_ring(self):
        self.assertEqual(self.ringed(space={"family": "cave"}), [])

    def test_the_gate_model_is_the_towns_by_default_and_the_cultures_where_it_has_one(self):
        self.assertEqual(self.ringed()[0]["gate_model"], {"path": "made-up/town", "width": 5.0, "height": 4.0, "depth": 2.0})
        self.assertEqual(self.ringed(culture="hill")[0]["gate_model"]["path"], "made-up/hill")

    def test_a_bronze_gate_in_a_members_words_is_the_bronze_gate(self):
        self.assertEqual(self.ringed(culture="hill", said={"3": "A great bronze gate bars the way."})[0]["gate_model"]["path"], "made-up/bronze")

    def test_a_bronze_gate_in_the_front_rooms_words_is_the_bronze_gate(self):
        self.assertEqual(self.ringed(said={"9": "Bronze gates stand to the south."})[0]["gate_model"]["path"], "made-up/bronze")


class WhichCampsARingClosesRound(unittest.TestCase):
    def closed(self, said, people="orcish", terrain="FIELD"):
        step = framed({"1": {}, "2": {}, "3": {}}, ["1", "2", "3"], said=said, terrain=terrain)
        with mock.patch.object(step.people, "read_culture", return_value=people):
            return door_models.palisaded(step, step.layout.spaces[CAVE])

    def test_an_orc_camp_whose_words_name_a_palisade_is_ringed_like_any_other(self):
        said = {"1": "A palisade of sharpened logs.", "2": "Inside the palisade the ground is churned."}
        self.assertTrue(self.closed(said, people="orcish"))
        self.assertTrue(self.closed(said, people="dunlending"))

    def test_an_orc_camp_whose_words_name_no_palisade_stays_open(self):
        self.assertFalse(self.closed({"1": "Filthy tents stand about."}))

    def test_a_delving_that_names_a_palisade_has_no_open_yard_to_ring(self):
        said = {"1": "A palisade of sharpened logs.", "2": "Inside the palisade the ground is churned."}
        self.assertFalse(self.closed(said, terrain="TUNNEL"))


class TheGateModelOfARing(unittest.TestCase):
    def model(self, culture, named, installed=True):
        with mock.patch.object(door_models.wall_kits, "ring_gates", lambda: GATES), \
                mock.patch.object(door_models, "exists", lambda path, project=None: installed):
            return door_models.ring_gate_model(culture, named)["name"]

    def test_a_named_gate_that_is_not_installed_falls_back_to_the_cultures(self):
        self.assertEqual(self.model("hill", "bronze", installed=False), "Hill")

    def test_a_name_the_table_does_not_hold_is_the_cultures_gate(self):
        self.assertEqual(self.model("hill", "iron"), "Hill")
        self.assertEqual(self.model("elven", "iron"), "Town")


class TheLonePoolOfAFrame(unittest.TestCase):
    def water(self, differ, shape):
        step = lone(terrain="WATER", name="A Still Pool")
        piece(step, "1")["grounds_differ"] = differ
        with mock.patch.object(water, "pool_shape", lambda w, rid: shape):
            return row(step)[10]

    def test_a_pool_whose_ground_differs_from_the_grounds_round_it_is_marked(self):
        self.assertEqual(self.water(True, [1.0, 0.0, 0.0, 0.0]), "pool")

    def test_a_creeks_run_is_marked_too(self):
        self.assertEqual(self.water(True, [2.0, 0.0, 1.0, 0.0]), "pool")

    def test_water_the_floor_draws_no_differing_ground_round_keeps_its_kind(self):
        self.assertEqual(self.water(False, [1.0, 0.0, 0.0, 0.0]), "lake")

    def test_water_with_no_pool_shape_keeps_its_kind(self):
        self.assertEqual(self.water(True, [0.0, 0.0, 0.0, 0.0]), "lake")

    def test_a_room_that_is_not_water_is_never_marked(self):
        step = lone(terrain="FIELD")
        piece(step, "1")["grounds_differ"] = True
        with mock.patch.object(water, "pool_shape", lambda w, rid: [1.0, 0.0, 0.0, 0.0]):
            self.assertEqual(row(step)[10], "")


def drawn(step, rid, centre=None, size=(1.0, 1.0), storey=None, scale=None):
    x, y, z = step.catalogue.rooms[rid]["coord"]
    held = piece(step, rid)
    held.update(centre=list(centre if centre is not None else (x, y)), size=list(size), cell=[x, y, z if storey is None else storey])
    if scale is not None:
        held["scale"] = scale
    return step


def apart():
    return drawn(drawn(world({"1": {}, "2": {}}), "1"), "2")


class TheWorldsRoomsDrawnOffTheirCell(unittest.TestCase):
    def test_a_room_drawn_on_its_cell_at_its_storey_and_full_size_has_no_row(self):
        self.assertEqual(frames.world_moved(apart()), {})

    def test_a_room_moved_to_another_place_is_written_where_it_is_drawn(self):
        step = drawn(apart(), "2", centre=(7.0, 3.0))
        self.assertEqual(frames.world_moved(step), {"2": [6.5, 2.5, 1.0, 1.0, 0, 1.0]})

    def test_a_room_moved_along_one_axis_alone_has_a_row(self):
        self.assertIn("2", frames.world_moved(drawn(apart(), "2", centre=(5.0, 1.0))))
        self.assertIn("2", frames.world_moved(drawn(apart(), "2", centre=(6.0, 0.0))))

    def test_a_room_drawn_on_another_storey_has_a_row_with_that_storey(self):
        step = drawn(apart(), "2", storey=-1)
        self.assertEqual(frames.world_moved(step), {"2": [4.5, -0.5, 1.0, 1.0, -1, 1.0]})

    def test_a_room_drawn_smaller_on_its_cell_has_a_row_with_its_scale(self):
        step = drawn(apart(), "2", scale=0.5)
        self.assertEqual(frames.world_moved(step), {"2": [4.5, -0.5, 1.0, 1.0, 0, 0.5]})

    def test_a_moved_room_drawn_smaller_holds_both(self):
        step = drawn(apart(), "2", centre=(9.0, 0.0), scale=0.25)
        self.assertEqual(frames.world_moved(step), {"2": [8.5, -0.5, 1.0, 1.0, 0, 0.25]})

    def test_a_smaller_rectangle_is_written_with_its_own_size(self):
        step = drawn(apart(), "2", centre=(5.0, 0.25), size=(1.0, 0.5), scale=0.707)
        self.assertEqual(frames.world_moved(step), {"2": [4.5, 0.0, 1.0, 0.5, 0, 0.707]})

    def test_a_larger_rectangle_round_its_cell_has_a_row(self):
        step = drawn(apart(), "2", size=(3.0, 1.0))
        self.assertEqual(frames.world_moved(step), {"2": [3.5, -0.5, 3.0, 1.0, 0, 1.0]})
        self.assertIn("2", frames.world_moved(drawn(apart(), "2", size=(1.0, 3.0))))

    def test_a_rectangle_that_keeps_its_cells_corner_and_grows_one_way_has_a_row(self):
        self.assertEqual(frames.world_moved(drawn(apart(), "2", centre=(5.5, 0.0), size=(2.0, 1.0))), {"2": [4.5, -0.5, 2.0, 1.0, 0, 1.0]})
        self.assertEqual(frames.world_moved(drawn(apart(), "2", centre=(5.0, 0.5), size=(1.0, 2.0))), {"2": [4.5, -0.5, 1.0, 2.0, 0, 1.0]})

    def test_a_rectangle_narrow_one_way_and_long_the_other_is_written_as_drawn(self):
        step = drawn(apart(), "2", centre=(8.0, -15.0), size=(0.5, 2.0), scale=0.5)
        self.assertEqual(frames.world_moved(step), {"2": [7.75, -16.0, 0.5, 2.0, 0, 0.5]})

    def test_a_scale_above_full_is_written_as_full_and_alone_makes_no_row(self):
        self.assertEqual(frames.world_moved(drawn(apart(), "2", scale=1.5)), {})
        step = drawn(apart(), "2", size=(2.0, 2.0), scale=1.5)
        self.assertEqual(frames.world_moved(step)["2"][5], 1.0)

    def test_a_scale_a_hair_under_full_is_full_and_one_past_the_slack_is_not(self):
        self.assertEqual(frames.world_moved(drawn(apart(), "2", scale=0.9995)), {})
        self.assertEqual(frames.world_moved(drawn(apart(), "2", scale=0.998))["2"][5], 0.998)

    def test_a_rectangle_off_its_cell_by_rounding_alone_is_on_its_cell(self):
        self.assertEqual(frames.world_moved(drawn(apart(), "2", centre=(5.000004, 0.0), size=(1.000004, 1.0))), {})
        self.assertIn("2", frames.world_moved(drawn(apart(), "2", centre=(5.001, 0.0))))
        self.assertIn("2", frames.world_moved(drawn(apart(), "2", size=(1.001, 1.0))))

    def test_a_row_keeps_its_scale_whole_and_its_corners_to_a_ten_thousandth(self):
        step = drawn(apart(), "2", centre=(474.5004, -93.0002), size=(0.4384, 0.2188), scale=0.21875)
        self.assertEqual(frames.world_moved(step)["2"], [474.2812, -93.1096, 0.4384, 0.2188, 0, 0.21875])

    def test_rooms_a_third_wide_meet_on_one_line(self):
        step = drawn(apart(), "2", centre=(5.0, 1.0 / 3.0), size=(2.0 / 3.0, 1.0), scale=1.0 / 3.0)
        self.assertEqual(frames.world_moved(step)["2"], [4.6667, -0.1667, 0.6666, 1.0, 0, 0.33333334])
        for start in (-180.5, 239.5, 474.25):
            rows = [frames.laid_rect(np.float32(start + i / 3.0), np.float32(0.0), np.float32(1.0 / 3.0), np.float32(1.0)) for i in range(3)]
            for west, east in itertools.pairwise(rows):
                self.assertLess(abs(west[0] + west[2] - east[0]), 1e-9, start)
            self.assertAlmostEqual(rows[-1][0] + rows[-1][2], start + 1.0, places=9)
            for row in rows:
                self.assertLess(abs(row[2] - 1.0 / 3.0), 1e-4)

    def test_a_room_of_a_frame_has_no_row_however_it_is_drawn(self):
        step = drawn(framed({"1": {}, "2": {}}, ["2"]), "2", centre=(9.0, 9.0), storey=2, scale=0.5)
        self.assertEqual(frames.world_moved(drawn(step, "1")), {})

    def test_every_room_off_its_cell_has_its_own_row(self):
        step = drawn(drawn(apart(), "1", storey=1), "2", scale=0.5)
        self.assertEqual(sorted(frames.world_moved(step)), ["1", "2"])


if __name__ == "__main__":
    unittest.main()
