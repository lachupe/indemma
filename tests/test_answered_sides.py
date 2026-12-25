import gzip
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT, HERE]
import test_transform_edge_land as made  # noqa: E402

from bake import recipe, step_folders  # noqa: E402
from bake.edge_land import answered_edges, answered_sides  # noqa: E402
from bake.edge_land import transform_edge_land as tel  # noqa: E402
from bake.land import side_ground  # noqa: E402
from bake.shared import world_io  # noqa: E402
from bake.shared.store import ENV as STORE_ENV  # noqa: E402
from bake.shared.store import Store  # noqa: E402

ASKED = "2:east|3:west"
OTHER = "3:east|4:west"
GROUND = side_ground.ground_of({"1": 2.0, "2": 3.0, "3": "off the land"}, {"1": "crown"}, {"2"}, {"1"}, {})


class SideGround(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.store = Store(os.path.join(folder.name, "pieces.sqlite"))
        self.addCleanup(self.store.close)

    def test_only_a_room_with_a_floor_has_ground(self):
        self.assertEqual(GROUND, {"1": {"floor": 2.0, "landform": "crown", "off": True}, "2": {"floor": 3.0, "hill": True}})

    def test_the_pieces_are_the_last_lands_rooms_and_marks_alone(self):
        side_ground.put(self.store, GROUND, {ASKED: {"coarse": "wood"}, OTHER: {"coarse": "ridge"}})
        side_ground.put(self.store, {"2": GROUND["2"]}, {OTHER: {"coarse": "ridge"}})
        self.assertEqual(side_ground.read(self.store.reader()), ({"2": GROUND["2"]}, {OTHER: {"coarse": "ridge"}}))

    def test_a_store_no_land_was_laid_into_is_refused(self):
        with self.assertRaises(LookupError):
            side_ground.read(self.store.reader())


class SmallStep(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.out, self.path = os.path.join(folder.name, "out"), os.path.join(folder.name, "pieces.sqlite")
        os.makedirs(self.out)
        self.map = made.write_inputs(os.path.join(folder.name, "inputs"), made.rooms_map(), {}, {})[0]
        made.put_table(self.path, self.map, made.asked_table())
        self.store = Store(self.path)
        self.addCleanup(self.store.close)
        with self.store.tx() as tx:
            for question, answer in ((made.SEA, True), (made.BANK, "")):
                tx.put(answered_edges.ANSWER, question, answer, tel.NAME)

    def run_step(self):
        composed = []

        def extras(map_path, path, ground, overlays, out, table=None):
            composed.append((ground, (table if table is not None else world_io.edge_table(path))["edges"]))
            return "the plan\nits rows\nits sides"
        with mock.patch.dict(os.environ, {STORE_ENV: self.path}), mock.patch.object(answered_sides.gem_fronts, "hand_fronts", return_value={}), \
                mock.patch.object(answered_sides.side_compose, "extras", side_effect=extras):
            answered_sides.run(self.map, self.out, say=made.QUIET)
        return composed

    def test_the_table_has_the_lands_answers_and_its_marks_in_the_file_and_the_piece(self):
        side_ground.put(self.store, GROUND, {ASKED: {"coarse": "wood"}, OTHER: {"coarse": "ridge", "coarse_why": "a spur"}})
        ((ground, composed),) = self.run_step()
        path = os.path.join(self.out, world_io.EDGES)
        with open(path, "rb") as handle:
            written = handle.read()
        edges = {record["key"]: record for record in json.loads(gzip.decompress(written))["edges"]}
        self.assertEqual(edges[ASKED]["kind"], "opening")
        self.assertNotIn("coarse", edges[ASKED])
        self.assertEqual({key: record["coarse"] for key, record in edges.items() if "coarse" in record}, {OTHER: "ridge"})
        self.assertEqual(ground, GROUND)
        self.assertEqual({record["key"]: record for record in composed}, edges)
        self.assertEqual(world_io.file_of(self.store.reader(), world_io.EDGES, "world"), written)
        self.assertIn("edges.var", os.listdir(self.out))

    def test_it_writes_nothing_before_the_land_was_laid(self):
        with self.assertRaises(LookupError):
            self.run_step()
        self.assertEqual(os.listdir(self.out), [])

    def test_the_kinds_no_step_writes_any_more_leave_the_store(self):
        side_ground.put(self.store, GROUND, {})
        with self.store.tx() as tx:
            for n, kind in enumerate(answered_sides.RETIRED):
                tx.put(kind, "a", n, "a step of old")
            tx.put("planes.land.tile", "a", 1, "planes")
        self.run_step()
        held = self.store.reader()
        self.assertEqual([kind for kind in answered_sides.RETIRED if held.keys(kind)], [])
        self.assertEqual(held.keys("planes.land.tile"), ["a"])


class Retired(unittest.TestCase):
    def test_no_other_step_reads_or_writes_a_retired_kind(self):
        for tag in recipe.RELEASE_STEPS:
            if tag != "7":
                kinds = set(step_folders.kind_reads(tag)) | set(step_folders.kind_writes(tag))
                self.assertEqual(kinds & set(answered_sides.RETIRED), set(), tag)


class Workers(unittest.TestCase):
    def test_one_and_four_workers_write_identical_edges_var(self):
        from bake.shared import game_rows
        edges = [{"key": "%d:east|%d:west" % (i, i + 1), "a": str(i), "dir_a": "east", "b": str(i + 1), "dir_b": "west",
                  "kind": "opening" if i % 2 == 0 else "closed", "span": float(i % 7), "tags": ["a", "b"]}
                 for i in range(1, 320)]
        doc = {"rooms": 320, "edges": edges, "doors": {"d1": {"kind": "wood"}}, "exit_doors": {}, "models": {}, "plots": []}
        with mock.patch.dict(os.environ, {"BAKE_PIECE_WORKERS": "1"}):
            one = game_rows.file_of("edges.json.gz", doc)
        with mock.patch.dict(os.environ, {"BAKE_PIECE_WORKERS": "4"}):
            four = game_rows.file_of("edges.json.gz", doc)
        self.assertEqual(one, four)


if __name__ == "__main__":
    unittest.main()
