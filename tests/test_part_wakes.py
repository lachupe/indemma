import os
import tempfile
import unittest
import unittest.mock
from types import SimpleNamespace

from bake.inputs import transform
from bake.room_rules.room_facts import reads
from bake.shared import code_ran

PART = "data/models/imported_pieces.json#*.entrance.looks:white_tower"
WHOLE = "data/models/imported_pieces.json"


class Tx:
    def __init__(self, loose, readers):
        self.held, self.index = loose, readers

    def loose(self, name):
        return self.held

    def readers(self, kind, tokens):
        return {room for token in tokens for room in self.index.get((kind, token), ())}


def step(parts=("reads",)):
    return SimpleNamespace(NAME="rooms", PARTS=parts)


def kept(parts):
    return SimpleNamespace(parts=parts)


class PartsReadTest(unittest.TestCase):
    def test_a_part_read_in_a_room_is_that_room_s_read(self):
        reads.begin()
        try:
            code_ran._handed({code_ran.path_of(PART): "1"})
        finally:
            found = reads.end()
        self.assertIn(PART, found)

    def test_a_part_read_with_no_room_open_is_a_loose_read_of_the_compute(self):
        with code_ran.loose_parts() as loose:
            code_ran._handed({code_ran.path_of(PART): "1"})
        self.assertEqual(loose, {PART})

    def test_a_whole_file_is_no_room_s_part(self):
        reads.begin()
        try:
            code_ran._handed({code_ran.path_of(WHOLE): "1"})
        finally:
            found = reads.end()
        self.assertEqual(found, set())


class MovedPartsTest(unittest.TestCase):
    def test_moved_parts_read_by_rooms_only_are_the_change_set(self):
        tx = Tx(frozenset(), {("reads", PART): {"room_a"}})
        self.assertEqual(transform.moved_parts(step(), tx, kept([PART])), [PART])

    def test_a_part_read_loose_makes_the_run_whole(self):
        tx = Tx(frozenset({PART}), {("reads", PART): {"room_a"}})
        self.assertIsNone(transform.moved_parts(step(), tx, kept([PART])))

    def test_a_store_that_kept_no_loose_reads_makes_the_run_whole(self):
        tx = Tx(None, {("reads", PART): {"room_a"}})
        self.assertIsNone(transform.moved_parts(step(), tx, kept([PART])))

    def test_a_part_no_room_holds_makes_the_run_whole(self):
        tx = Tx(frozenset(), {})
        self.assertIsNone(transform.moved_parts(step(), tx, kept([PART])))

    def test_a_step_with_no_parts_index_or_no_moved_parts_is_never_partial(self):
        tx = Tx(frozenset(), {("reads", PART): {"room_a"}})
        self.assertIsNone(transform.moved_parts(step(()), tx, kept([PART])))
        self.assertIsNone(transform.moved_parts(step(), tx, kept(None)))


class KeptPartsTest(unittest.TestCase):
    def kept(self, tables, current=True, dynamic=()):
        made = code_ran.Kept.__new__(code_ran.Kept)
        made.tables, made.current, made.dynamic = list(tables), current, dict.fromkeys(dynamic, "")
        return made

    def test_only_moved_parts_with_current_code_are_parts(self):
        self.assertFalse(self.kept([PART])._whole_moved())
        self.assertTrue(self.kept([PART, WHOLE])._whole_moved())
        self.assertTrue(self.kept([PART], dynamic=["x" + code_ran.UNKNOWN])._whole_moved())


if __name__ == "__main__":
    unittest.main()


class StepsKeepPartTokensTest(unittest.TestCase):
    def test_edges_take_a_moved_part_as_a_token_and_keep_it_in_their_reads(self):
        from bake.edges import per_room, transform_edges
        self.assertEqual(transform_edges.tokens_of([(transform.PART, PART)], None), {PART})
        held = SimpleNamespace(catalogue=SimpleNamespace(keys={}))
        self.assertEqual(per_room.token_of(held, PART), PART)
        self.assertEqual(transform_edges.STEP.PARTS, (per_room.READS, per_room.FACTS))

    def test_rooms_keep_the_parts_a_room_read_in_its_reads_piece(self):
        from bake.rooms import transform_rooms
        world = SimpleNamespace(catalogue=SimpleNamespace(keys={"1": "room_a"}))
        with unittest.mock.patch("bake.room_rules.room_facts.facts.room_of", side_effect=lambda w, rid: reads.touch_all({PART, "1", "x"}) or {}):
            _record, read = transform_rooms.one(world, "1")
        self.assertEqual(read, sorted([PART, "room_a"]))
        self.assertEqual(transform_rooms.STEP.PARTS, (transform_rooms.READS,))

    def test_rooms_read_a_place_s_record_and_wake_when_it_moves(self):
        from bake.rooms import transform_rooms
        from bake.shared.store import Store
        from tests.test_room_facts import BASE, put_layout, write_map, write_project
        with tempfile.TemporaryDirectory(prefix="rooms_space_") as folder:
            path, project = os.path.join(folder, "map"), os.path.join(folder, "project")
            write_map(path, BASE)
            write_project(project)
            store = Store(os.path.join(folder, "pieces.sqlite"))
            try:
                put_layout(store, path)
                with store.tx() as tx:
                    tx.put("layout_space", "space:town", {"icon": "town"}, "layout_rooms")
                    tx.refresh_index(transform_rooms.READS, iter)
                with unittest.mock.patch.dict(transform_rooms.RUN, {"map": path}):
                    for local in (False, True):
                        with store.tx() as tx:
                            made = transform_rooms.world_of(tx, SimpleNamespace(notes={}, project=project), local=local)
                            with unittest.mock.patch("bake.room_rules.room_facts.facts.room_of", side_effect=lambda w, rid: {"icon": w.layout.space("space:town").get("icon")}):
                                rid = min(made.catalogue.rooms, key=int)
                                record, read = transform_rooms.one(made, rid)
                            self.assertEqual(record, {"icon": "town"})
                    key = made.catalogue.keys[rid]
                    with store.tx() as tx:
                        tx.put(transform_rooms.READS, key, read, transform_rooms.NAME)
                    with store.tx() as tx:
                        tx.refresh_index(transform_rooms.READS, iter)
                        woken = transform_rooms.wakes([("layout_space", "space:town")], tx, SimpleNamespace(notes={}))
                self.assertEqual(woken, {key})
            finally:
                store.close()
        self.assertIn("layout_space", transform_rooms.INPUTS)
