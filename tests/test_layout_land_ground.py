"""The layout's ground on a land step's land (bake/layout_py/ground_choice.py GroundHeight/GroundChoice, land_read.py, layout_land.py
land reads; bake/shared/land_samples.py the one drawn land): each rule on a made-up land folder and a made-up map.

    python3 -m pytest -q tests/test_layout_land_ground.py
"""
import json
import math
import os
import sys
import tempfile
import unittest

import numpy as np

TESTS = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.dirname(TESTS), TESTS]
from test_layout_ground import made, room  # noqa: E402
from test_layout_land_input import BOX, made_land  # noqa: E402

from bake.layout_py import edge_doors, ground_choice, land_read, layout_land, map_catalogue  # noqa: E402
from bake.layout_py import world_surface as ws  # noqa: E402
from bake.shared import land_samples, vec32  # noqa: E402

HIGH = 3.0


def plain(rooms):
    catalogue, overlay, layout = made(rooms, frame="")
    for name in ("house_floors", "rock_floors", "open_skies", "laid_floors"):
        catalogue.props[name] = {}
    catalogue.props["place_floors"] = None
    layout.props["_catalogue_ref"] = catalogue
    layout.ground.props.update({"_land_rooms": {}, "_land_rooms_of": None, "_surface_known": {}, "_surface_version": -1})
    return catalogue, overlay, layout


class OnLand(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        ws.pack_cached.cache_clear()

    def surface(self, **kw):
        kw.setdefault("land", {(2, 0): HIGH})
        return ws.WorldSurface.of_folder(made_land(os.path.join(self.tmp.name, "land"), **kw))

    def laid(self, rooms, **kw):
        catalogue, overlay, layout = plain(rooms)
        land_read.take_land(layout, self.surface(**kw).sampler())
        return catalogue, layout

    def test_taking_the_land_holds_its_fine_grid_and_counts_a_surface_version(self):
        _, layout = self.laid({"a": room("a", 2, 0, "FIELD")})
        land = layout.ground.land
        self.assertEqual((land.source, land.per, land.west, land.north, land.wide, land.deep), (ground_choice.FINE, 8, 0, 1, 70, 3))
        self.assertIs(land.surface, layout.land.sampler.get_object())
        self.assertEqual(layout.surface_version, 1)
        self.assertEqual(layout.land.sampler.text, "RefCounted(world_surface.gd)::height_at")

    def test_the_drawn_land_is_the_cells_height_inside_and_nothing_off_the_grid(self):
        _, layout = self.laid({"a": room("a", 2, 0, "FIELD")})
        self.assertEqual(ground_choice.at_cell(layout, (2, 0, 0)), HIGH)
        self.assertEqual(ground_choice.at_cell(layout, (5, 0, 0)), 0.0)
        self.assertEqual(ground_choice.land_at_point(layout, -16.0 * 3, 0.0), 0.0)
        self.assertEqual(ground_choice.land_under(layout, "a"), HIGH)

    def test_the_point_read_rounds_the_fine_index_to_float32_as_godot_does(self):
        fine = np.zeros((8, 8), np.float16)
        fine[:, 4:] = 1.0
        box = {"west": 0, "north": 0}
        east = 0.0625 - 1e-9
        index = vec32.r((east + 0.5) * 8 - 0.5)
        self.assertEqual(index, 4.0)
        self.assertEqual(land_samples.sample_drawn(fine, None, box, east, 0.0), 1.0)

    def test_the_lattice_reads_the_grid_rows_by_z_and_is_float32(self):
        _, layout = self.laid({"a": room("a", 2, 0, "FIELD")})
        heights = ground_choice.lattice(layout, (28.0, -4.0), 4.0, 3)
        self.assertEqual(heights, [HIGH] * 9)
        self.assertEqual(ground_choice.lattice(layout, (16.0 * 80, 0.0), 4.0, 2), [0.0] * 4)

    def test_a_house_model_stands_on_the_land_unless_its_floor_is_stated_built(self):
        catalogue, layout = self.laid({"a": room("a", 2, 0, "INDOORS"), "b": room("b", 3, 0, "INDOORS")}, owned=[(2, 0), (3, 0)])
        catalogue.props["house_floors"] = {"a": "res://a.tscn", "b": "res://b.tscn"}
        layout.places.hand["b"] = {"built_floor": True}
        self.assertEqual([ground_choice.house(catalogue, layout, r) for r in "ab"], [True, False])
        self.assertEqual([ground_choice.built(layout, r) for r in "ab"], [False, True])
        self.assertEqual([ground_choice.land_holds(layout, r) for r in "ab"], [True, False])

    def test_a_room_the_land_holds_stands_on_it_unless_built(self):
        _, layout = self.laid({"a": room("a", 2, 0, "FIELD"), "b": room("b", 3, 0, "INDOORS"), "c": room("c", 4, 0, "FIELD")},
                              owned=[(2, 0), (3, 0)])
        self.assertTrue(ground_choice.land_holds(layout, "a"))
        self.assertFalse(ground_choice.land_holds(layout, "b"))
        self.assertFalse(ground_choice.land_holds(layout, "c"))
        self.assertEqual(layout.ground._surface_known, {"ra": True, "rb": False, "rc": False})
        layout.props["version"] = 1
        ground_choice.land_holds(layout, "c")
        self.assertEqual((layout.ground._surface_known, layout.ground._surface_version), ({"rc": False}, 1))

    def test_a_fixed_floor_comes_before_the_land_and_a_reach_level_after(self):
        heights = {"rooms": {}, "fixed": {"a": {"floor": 7.25}}, "spaces": {}}
        _, layout = self.laid({"a": room("a", 2, 0, "FIELD"), "b": room("b", 2, 1, "FIELD")}, heights=heights, owned=[(2, 0)])
        self.assertEqual(ground_choice.baked_floor(layout, "a"), 7.25)
        self.assertEqual(ground_choice.fine_floor(layout, "a"), 7.25)
        self.assertEqual(ground_choice.room_floor(layout, "a"), 7.25)
        self.assertEqual(ground_choice.raise_of(layout, "a"), 0.0)
        self.assertEqual(ground_choice.baked_floor(layout, "b"), 0.0)
        self.assertTrue(ground_choice.is_fixed(layout, "a") and ground_choice.land_under_deck(layout, "a"))

    def test_a_house_on_a_slab_over_the_channel_stands_on_its_slab_and_one_beside_it_on_the_land(self):
        course = {"centre": [2, 0], "path": [[0, -24], [0, 24]], "width": 5.2}
        _, layout = self.laid({"a": room("a", 2, 0, "INDOORS"), "b": room("b", 3, 0, "INDOORS"), "c": room("c", 4, 0, "INDOORS")}, owned=[(2, 0), (3, 0)])
        plate = {"f": 9.5, "channel": course, "slab": True}
        layout.ground.land.surface.plates.update({"a": {**plate, "c": [2, 0]}, "b": {**plate, "c": [3, 0]}, "c": {"f": 9.5, "c": [2, 0], "channel": course}})
        self.assertEqual([ground_choice.room_floor(layout, r) for r in "abc"], [9.5, 0.0, 0.0])

    def test_a_room_in_a_reach_stands_at_its_level(self):
        water = ([{"id": 1, "level": 0.5}, {"id": 2, "level": 1.75}], [[0, 0, 1, 2]])
        _, layout = self.laid({"7": room("7", 2, 0, "WATER")}, water=water, owned=[(2, 0)])
        self.assertEqual(ground_choice.reach_of(layout, "7"), 2)
        self.assertEqual(ground_choice.baked_floor(layout, "7"), 1.75)
        self.assertTrue(ground_choice.waded(layout, "7"))

    def test_a_realised_room_not_baked_on_land_has_no_fine_floor(self):
        heights = {"rooms": {"a": {"floor": 2.0, "land": True}}, "fixed": {}, "spaces": {}}
        _, layout = self.laid({"a": room("a", 2, 0, "FIELD"), "b": room("b", 2, 1, "FIELD")}, heights=heights)
        layout.rects.realised.update({"a": "space:x", "b": "space:x"})
        self.assertEqual(ground_choice.land_room_ids(layout), {"a": True})
        self.assertTrue(ground_choice.baked_land_room(layout, "a"))
        self.assertTrue(math.isnan(ground_choice.fine_floor(layout, "b")))

    def test_a_space_reads_its_level_and_meets_from_the_heights(self):
        heights = {"rooms": {"a": {"floor": 2.0, "level": 1.0, "stand": 2.5}}, "fixed": {}, "spaces": {"space:x": {"level": 1.5, "meets": [["a", 0]]}}}
        _, layout = self.laid({"a": room("a", 2, 0, "FIELD")}, heights=heights)
        self.assertEqual(layout_land.space_level(layout, "space:x"), 1.5)
        self.assertEqual(layout_land.space_meets(layout, "space:x"), [["a", 0]])
        self.assertTrue(math.isnan(layout_land.space_level(layout, "space:y")))
        self.assertTrue(math.isnan(layout_land.baked_floor(layout, "a")))
        layout.rects.realised["a"] = "space:x"
        self.assertEqual(layout_land.baked_floor(layout, "a"), 2.5)

    def test_the_cell_facts_say_land_and_no_land_off_the_box(self):
        _, layout = self.laid({"a": room("a", 2, 0, "FIELD")})
        self.assertTrue(land_read.cell_land(layout, (2, 0, 0)))
        self.assertFalse(land_read.cell_land(layout, (90, 0, 0)))
        self.assertEqual(land_read.side_bank(layout, "a", 0), "")

    def test_no_land_answers_nothing(self):
        _, _, layout = plain({"a": room("a", 2, 0, "FIELD")})
        self.assertEqual(ground_choice.at_cell(layout, (2, 0, 0)), 0.0)
        self.assertFalse(ground_choice.land_holds(layout, "a"))
        self.assertTrue(math.isnan(ground_choice.baked_floor(layout, "a")))
        self.assertFalse(land_read.cell_land(layout, (2, 0, 0)))


class EdgeTable(unittest.TestCase):
    def test_the_edge_doors_are_the_catalogues_first_meta(self):
        catalogue = map_catalogue.Catalogue.__new__(map_catalogue.Catalogue)
        catalogue.rooms, catalogue.server_ids, catalogue.cells = {}, {}, {}
        for name in ("source_path", "source_hash", "xml_version", "lineage_state", "lineage_why"):
            setattr(catalogue, name, "")
        for name in ("warnings", "markers", "mob_marks", "unresolved_keys", "fingerprints_carried", "fingerprint_census", "fingerprints",
                     "keys"):
            setattr(catalogue, name, {})
        made = catalogue.godot({}, {"sides": {}, "doors": {"5:north": {"look": "arch"}}})
        self.assertEqual(list(made.meta)[0], edge_doors.HELD)
        doors = edge_doors.of(made)
        self.assertTrue(edge_doors.has(doors, "5", "north"))
        self.assertEqual(edge_doors.look_at(doors, "5", 1), "arch")
        self.assertNotIn(edge_doors.HELD, catalogue.godot({}).meta)


if __name__ == "__main__":
    unittest.main()
