import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from bake import play_zones
from bake.inputs import hand_layers, readings_sides, regions
from bake.shared import hand_layer_files, keys, map_seed
from bake.side_plan import open_sides


class HandRoomKeyReaders(unittest.TestCase):
    def setUp(self):
        scratch = self.enterContext(tempfile.TemporaryDirectory())
        self.overlays = Path(scratch, "overlays")
        self.overlays.mkdir()
        self.enterContext(patch.object(hand_layer_files, "OVERLAYS", str(self.overlays)))
        self.seed_path = str(Path(scratch, "seed"))
        self.anchors = {str(i): str(100 + i) for i in range(1, keys.LINEAGE_MIN_ANCHORS + 1)}
        self.unserved = max(map(int, self.anchors)) + 1
        self.enterContext(patch.object(keys, "read_lineage", return_value={"anchors": self.anchors}))
        rooms = [map_seed.Room(keys.room_key(i, server), [("id", i), ("coord", "0 0 0")])
                 for i, server in self.anchors.items()]
        rooms.append(map_seed.Room(keys.unserved_key(self.unserved), [("id", str(self.unserved)), ("coord", "0 0 0")]))
        map_seed.write(self.seed_path, map_seed.Seed([], rooms, []))

    def write(self, layer, doc):
        Path(hand_layers.path_of(layer)).write_text(json.dumps(doc), encoding="utf-8")

    def test_room_tables_reject_bare_ids(self):
        for layer, doc in (
            ("sea_sides", {"rooms": {"1": {}}}),
            ("land", {"open_water_sides": {"1": ["west"]}}),
            ("survey_curated", {"rooms": {"1": {}}}),
            ("play_zones", {"play_zones": [{"id": "test", "rooms": {"1": {}}}]}),
        ):
            with self.subTest(layer=layer):
                self.write(layer, doc)
                with self.assertRaisesRegex(hand_layers.HandLayerError, "portable room key"):
                    hand_layers.read(layer)

    def test_region_overrides_follow_lineage(self):
        rooms = {i: {"server": server} for i, server in self.anchors.items()}
        rooms["42"] = {}
        data = {"rooms": {"mm:42": {"land": {"form": {"ridge": 1.8}}},
                          "mume:101": {"land": {"form": {"ridge": 0.3}}}}}
        data["rooms"]["mm:1"] = {"land": {"form": {"ridge": 1.5}}}

        def ridges():
            return [row["ridge"] for row in regions.forms_for_rooms(rooms, ["42", "1"], data)]

        self.assertEqual(ridges(), [1.8, 0.3])
        with patch.object(keys, "read_lineage", return_value={"anchors": {}}):
            self.assertEqual(ridges(), [1.0, 0.3])

    def test_water_sides_bind_both_key_forms(self):
        self.write("sea_sides", {"rooms": {keys.unserved_key(self.unserved): {"treatment": "open_sea", "sides": ["east"]}}})
        self.write("land", {"open_water_sides": {"mume:101": ["west"]}})
        sides, sea = open_sides.hand_open_sides(self.seed_path)
        self.assertEqual(sides, {"1": ["west"], str(self.unserved): ["east"]})
        self.assertEqual(sea, [str(self.unserved)])

    def test_sea_readings_bind_portable_keys(self):
        key = keys.unserved_key(self.unserved)
        self.write("sea_sides", {"rooms": {key: {"treatment": "open_sea", "sides": ["west"]}}})
        rooms = {int(i): {"server": server, "at": [int(i), 0, 0], "exs": {}, "desc": ""}
                 for i, server in self.anchors.items()}
        rooms[self.unserved] = {"at": [100, 0, 0], "exs": {}, "desc": ""}
        plan, _ = readings_sides.plan(rooms, keys.overlay_keys(rooms), {}, {})
        self.assertEqual(plan[key]["boundaries"], {"west": "none"})

    def test_play_zones_keep_map_ids_in_the_compiled_document(self):
        row = {"id": "test", "scale": 0.5, "reason": "test", "author": "test", "made": "2026-12-10",
               "zone": {"disc": {"at": [0, 0]}}, "rooms": {"mume:101": {}, keys.unserved_key(self.unserved): {}}}
        result = play_zones.build([row], resolve=keys.map_resolver(self.seed_path))
        self.assertEqual(set(result["rooms"]), {"1", str(self.unserved)})

    def test_play_zones_report_a_shipped_mm_key_on_an_unchecked_map(self):
        key = keys.unserved_key(self.unserved)
        row = {"id": "test", "scale": 0.5, "reason": "test", "author": "test", "made": "2026-12-10",
               "zone": {"disc": {"at": [0, 0]}}, "rooms": {key: {}}}
        result = play_zones.build([row], resolve=keys.resolver({self.unserved: {}}))
        self.assertEqual(result["rooms"], {})
        self.assertEqual([entry["room"] for entry in result["refused"]], [key])


if __name__ == "__main__":
    unittest.main()
