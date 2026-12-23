# tier: fast
import json
import os
import tempfile
import unittest

from bake.layout_rooms import stair_pieces, transform_layout_rooms
from bake.layout_rooms.kinds import STAIR
from bake.people import people_pieces, transform_people
from bake.inputs import folk
from bake.shared import room_ids, store as store_mod

PEOPLE = {"mume:1": {"people": "dwarven", "by": "region", "id": "11"},
          "mume:2": {"people": "", "by": "none", "id": "12"},
          "lineage:13": {"people": "elven", "by": "room", "id": "13"}}
STAIRS = {"mume:1": {"down": {"anchor": [0.5, 0.5]}}, "lineage:13": {"up": {"anchor": [0.0, 0.25]}}}
KEYS = {"11": "mume:1", "12": "mume:2", "13": "lineage:13"}


class Stored(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.store = store_mod.Store(os.path.join(self.tmp.name, "pieces.sqlite"))

    def tearDown(self):
        self.store.close()
        self.tmp.cleanup()

    def test_the_people_pieces_read_as_the_files_ids(self):
        with self.store.tx() as tx:
            for key, value in PEOPLE.items():
                tx.put(people_pieces.KIND, key, value, transform_people.NAME)
            tx.set_step(transform_people.NAME, "code")
        doc = transform_people.document(PEOPLE, [])
        self.assertEqual(people_pieces.ids_of(self.store.reader()), folk.ids_of(doc))
        built = people_pieces.doc_of(self.store.reader())
        self.assertEqual((built["people"], built["ids"], built["by"]), (doc["people"], doc["ids"], doc["by"]))

    def test_a_store_the_people_step_never_ran_on_is_an_error_not_no_people(self):
        with self.assertRaises(people_pieces.NoPeople):
            people_pieces.ids_of(self.store.reader())

    def test_a_map_with_no_known_people_reads_as_no_people(self):
        with self.store.tx() as tx:
            tx.set_step(transform_people.NAME, "code")
        self.assertEqual(people_pieces.ids_of(self.store.reader()), {})

    def test_the_stair_pieces_read_as_the_files_rooms(self):
        with self.store.tx() as tx:
            for key, ends in STAIRS.items():
                tx.put(STAIR, key, ends, transform_layout_rooms.NAME)
            for room, key in KEYS.items():
                tx.put(room_ids.KIND, key, {"map_id": int(room)}, "ingest")
            tx.set_step(transform_layout_rooms.NAME, "code")
            stairs = dict(tx.all(STAIR))
        text = json.loads(transform_layout_rooms.stairs_text(stairs, KEYS))
        self.assertEqual(stair_pieces.ids_of(self.store.reader()), text["rooms"])

    def test_a_store_the_layout_step_never_ran_on_is_an_error_not_no_stairs(self):
        with self.assertRaises(stair_pieces.NoStairs):
            stair_pieces.ids_of(self.store.reader())

    def test_a_store_without_the_maps_rooms_is_an_error_not_no_stairs(self):
        with self.store.tx() as tx:
            tx.set_step(transform_layout_rooms.NAME, "code")
        with self.assertRaises(room_ids.NoRooms):
            stair_pieces.ids_of(self.store.reader())


if __name__ == "__main__":
    unittest.main()
