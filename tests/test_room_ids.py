# tier: fast
"""The one reader of which MMapper id a room key names (bake/shared/room_ids.py): the ingest's `room` pieces pair the same rooms, by the same
keys, as the parsed map does.

    python3 -m unittest tests.test_room_ids
"""
import os
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.dirname(HERE), HERE]
from test_transform_rules import put_map, write_inputs  # noqa: E402

from bake.inputs import room_reading  # noqa: E402
from bake.shared import keys, room_ids  # noqa: E402
from bake.shared.store import Store  # noqa: E402

ROOMS = {7: ["30", 'Seven "map_id": 9', "Bree", "FIELD", (0, 0, 0), {"east": [12]}], 12: ["", "Twelve", "Bree", "FIELD", (1, 0, 0), {}],
         100: ["4", "Hundred", "Bree", "FIELD", (2, 0, 0), {}]}


class Pairs(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder = folder.name
        self.store = Store(os.path.join(self.folder, "pieces.sqlite"))
        self.addCleanup(self.store.close)

    def put(self, name, rooms):
        path = write_inputs(os.path.join(self.folder, name), rooms, {}, {})[0]
        with self.store.tx() as tx:
            put_map(tx, path)
        return {key: str(room) for room, key in keys.overlay_keys(room_reading.load(path)).items()}

    def test_the_pieces_pair_the_rooms_as_the_map_does(self):
        paired = self.put("map", ROOMS)
        self.assertEqual(room_ids.ids_of(self.store.reader()), paired)
        self.assertEqual(paired, {"mume:30": "7", "mm:12": "12", "mume:4": "100"})

    def test_a_room_gone_or_numbered_anew_is_followed(self):
        self.put("before", ROOMS)
        after = {8: ROOMS[7][:5] + [{}], 12: ROOMS[12]}
        self.assertEqual(self.put("after", after), room_ids.ids_of(self.store.reader()))
        self.assertEqual(room_ids.ids_of(self.store.reader()), {"mume:30": "8", "mm:12": "12"})

    def test_a_store_without_rooms_or_with_a_room_without_an_id_stops(self):
        with self.assertRaises(room_ids.NoRooms):
            room_ids.ids_of(self.store.reader())
        with self.store.tx() as tx:
            tx.put(room_ids.KIND, "mm:1", {"name": "One"}, "ingest")
        with self.assertRaises(room_ids.NoRooms):
            room_ids.ids_of(self.store.reader())


if __name__ == "__main__":
    unittest.main()
