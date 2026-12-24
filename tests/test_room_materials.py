"""bake/inputs/room_materials.py (FIX.1569): a room's floor and state are the highest overlay layer's, whichever reader asks. Each layer of
overlay_defaults.DEFAULTS in turn holds the value that must count over every layer below it, and each reader of a floor or a state is asked
for it; made-up rooms in a made-up project folder, no map numbers.

    python3 -m unittest tests.test_room_materials
"""
import json
import os
import shutil
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.inputs import pandora_survey, room_materials, room_reading  # noqa: E402
from bake.rooms import room_floors  # noqa: E402
from bake.shared import call_cache, code_ran, keyed_table  # noqa: E402
from bake.shared import keys as room_keys  # noqa: E402
from bake.surface import cover_stage, desolation, road_surfaces  # noqa: E402
from bake.tools import road_looks_census  # noqa: E402

KEY = "mume:1"
LOW = {"state": "worn", "floor": "marble", "how": {"floor": "stated"}}
HIGH = {"state": "ruined", "floor": "flagstones", "how": {"floor": "stated", "state": "stated"}}
LAYERS = room_materials.LAYERS
ROOM = {"terrain": "ROAD", "name": "a road", "desc": "", "exs": {}, "xf": {}}


class Project(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.folder, True)
        patch = mock.patch.object(code_ran, "PROJECT", self.folder)
        patch.start()
        self.addCleanup(patch.stop)
        for rel in LAYERS:
            self.put(rel, {})

    def put(self, rel, rooms):
        path = keyed_table.path_of(rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as handle:
            json.dump({"rooms": rooms}, handle)

    def win_at(self, at, high=HIGH, low=LOW):
        """Every layer below LAYERS[at] states `low`, LAYERS[at] states `high`, the layers above it state nothing."""
        for number, rel in enumerate(LAYERS):
            self.put(rel, {KEY: {"materials": low if number < at else high}} if number <= at else {})


class Resolver(Project):
    def test_the_highest_layer_that_states_a_room_wins(self):
        for at, rel in enumerate(LAYERS):
            with self.subTest(rel):
                self.win_at(at)
                self.assertEqual(room_materials.resolve(), {KEY: HIGH})

    def test_a_layer_above_with_a_row_replaces_the_lower_one_whole(self):
        self.put(LAYERS[3], {KEY: {"materials": LOW}})
        self.put(LAYERS[-1], {KEY: {"materials": {"floor": "planks"}}})
        self.assertEqual(room_materials.resolve(), {KEY: {"floor": "planks"}})

    def test_rooms_of_different_layers_are_all_there(self):
        self.put(LAYERS[2], {"mume:1": {"materials": LOW}})
        self.put(LAYERS[4], {"mume:2": {"materials": HIGH}, "mume:3": {"quote": "q"}})
        self.assertEqual(room_materials.resolve(), {"mume:1": LOW, "mume:2": HIGH})

    def test_a_missing_layer_is_refused(self):
        os.remove(keyed_table.path_of(LAYERS[5]))
        with self.assertRaises(FileNotFoundError):
            room_materials.resolve()

    def test_the_layers_are_the_overlays_in_their_order_without_the_found_one(self):
        from bake.shared import overlay_defaults
        self.assertEqual(LAYERS, overlay_defaults.DEFAULTS[1:])

    def test_a_step_that_resolves_is_keyed_by_the_materials_of_every_layer(self):
        with code_ran.step("a materials reader", root=self.folder) as run:
            room_materials.resolve()
            held = run.tables()
        for rel in LAYERS:
            self.assertTrue([part for part in held if part.startswith(rel + "#")], rel)
        self.assertEqual(run.layers(), [])


class Readers(Project):
    def test_the_roads_pave_the_highest_layers_floor_and_wear_its_state(self):
        for at, rel in enumerate(LAYERS):
            self.win_at(at)
            with self.subTest(rel), mock.patch.object(road_surfaces, "recorded_streets", return_value={}):
                roads, _census = road_surfaces.run({1: ROOM}, {1: KEY}, {"1": {"core": True}}, {}, lambda _id: "A", stored_path=self.folder)
                self.assertEqual(roads["1"][::2], ("flagstones", "floor"))
                self.assertEqual(roads["1"][1], "ruined")

    def test_the_desolation_record_takes_the_highest_layers_state(self):
        for at, rel in enumerate(LAYERS):
            self.win_at(at, high={"state": "abandoned"}, low={"state": "worn"})
            code_ran.clear_memos()
            self.addCleanup(code_ran.clear_memos)
            with self.subTest(rel), code_ran.step("a desolation record", root=self.folder), \
                    mock.patch.object(room_reading, "load", return_value={1: {**ROOM, "terrain": "FIELD"}}), \
                    mock.patch.object(room_reading, "by_key", return_value=({1: KEY}, {KEY: 1})), \
                    mock.patch.object(cover_stage, "load_readings", return_value={}), \
                    mock.patch.object(call_cache, "kept", side_effect=lambda _name, _a, _files, _b, make, _roots: make()):
                records, _census = desolation.record("a map")
                self.assertEqual((records["1"]["state"], records["1"]["basis"]), ("abandoned", "materials"))

    def test_the_floors_take_the_highest_layers_materials(self):
        for at, rel in enumerate(LAYERS):
            self.win_at(at)
            with self.subTest(rel), mock.patch.object(pandora_survey, "load_mmapper", return_value={}), \
                    mock.patch.object(room_keys, "overlay_keys", return_value={1: KEY}):
                said, key_of = room_floors.readings_materials("a map")
                self.assertEqual((said, key_of), ({"1": HIGH}, {"1": KEY}))

    def test_the_road_looks_census_takes_the_highest_layers_culture(self):
        city = {1: {**ROOM, "terrain": "CITY"}}
        for at, rel in enumerate(LAYERS):
            self.win_at(at, high={"culture": "elven"}, low={"culture": "dwarven"})
            with self.subTest(rel), mock.patch.object(road_looks_census, "STREETS", {"1": "flags"}), \
                    mock.patch.object(room_reading, "load", return_value=city), \
                    mock.patch.object(room_reading, "by_key", return_value=({1: KEY}, {KEY: 1})), \
                    mock.patch.object(road_looks_census, "OVERLAYS", os.path.join(self.folder, "data", "overlays")):
                _mm, (_counts, _found, look) = road_looks_census.run("a map")
                self.assertEqual(look[1], road_surfaces.street_surface("flags", {"culture": "elven"}))


if __name__ == "__main__":
    unittest.main()
