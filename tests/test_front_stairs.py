"""The front stairs (FEAT.517 S4b, fact way.front_stair): the placed ways of every space's front room and entrance entered up or down,
decided once by the edge step with no land (bake/steps/bake_edges.gd, FrontStairs.made()), exported by bake/transform_edges.py as
front_stairs.json beside its table, read by the bake facts step (its folder holds them and no land), copied into each stage's folder by
the land bake (tools/world_bake.py), and read by every load with land through RoomLayout.placed_ways(). The ways step writes those rooms'
records as the file says: in a bake folder holding both files, every room of front_stairs.json has way records equal to its entry.

    python3 -m unittest tests.test_front_stairs
"""
import gzip
import json
import os
import sys
import tempfile
import unittest
from types import SimpleNamespace

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT, HERE, os.path.join(ROOT, "tools"), os.path.join(ROOT, "bake")]
import test_transform_edges as edges_test  # noqa: E402
from test_transform_rules import write_inputs  # noqa: E402
from bake import recipe, transform_edges  # noqa: E402

MAP = "/m/map.xml"


def stair(at, name, far):
    return {"at": at, "facing": 0.0, "size": [4.3, 6.0], "way": "stairs", "placed_by": "default", "room_name": name, "far": far,
            "keep_spot": True, "place": {"at": at, "facing": 0.0}}


STAIRS = {"2": {"up": stair([5.6, 4.5], "Room 2", "3")}, "3": {"down": stair([-5.6, 4.5], "Room 3", "2")}}


def read(path):
    with open(path, "rb") as handle:
        return handle.read()


class Export(unittest.TestCase):
    def test_the_edge_step_exports_the_front_stairs_beside_its_table_cold_equal_incremental(self):
        with tempfile.TemporaryDirectory() as tmp:
            inputs = write_inputs(os.path.join(tmp, "inputs"), edges_test.rooms_map(), {}, {})
            store = os.path.join(tmp, "s.sqlite")
            out = os.path.join(tmp, "edges.json.gz")
            edges_test.run(store, inputs, edges_test.Producer(tmp, edges_test.full_table(), stairs=STAIRS), out)
            doc = json.loads(read(os.path.join(tmp, transform_edges.STAIRS)))
            self.assertEqual(doc, {"schema": transform_edges.STAIRS_SCHEMA, "rooms": STAIRS})
            edited = write_inputs(os.path.join(tmp, "edited"), edges_test.rooms_map({3: "Room three"}), {}, {})
            moved = {"2": {"up": stair([1.0, 2.0], "Room 2", "3")}}
            incremental = os.path.join(tmp, "inc", "edges.json.gz")
            cold = os.path.join(tmp, "cold", "edges.json.gz")
            edges_test.run(store, edited, edges_test.Producer(tmp, edges_test.full_table(), stairs=moved), incremental)
            edges_test.run(os.path.join(tmp, "cold.sqlite"), edited, edges_test.Producer(tmp, edges_test.full_table(), stairs=moved), cold)
            self.assertEqual(read(os.path.join(tmp, "inc", transform_edges.STAIRS)), read(os.path.join(tmp, "cold", transform_edges.STAIRS)))
            self.assertEqual(json.loads(read(os.path.join(tmp, "inc", transform_edges.STAIRS)))["rooms"], moved)


class Recipe(unittest.TestCase):
    def test_the_edges_run_before_the_bake_facts_which_read_their_front_stairs_and_no_land(self):
        work = "/w"
        steps = recipe.inputs(MAP, work)
        titles = [title for title, _ in steps]
        edges = steps[[t.startswith("edges") for t in titles].index(True)]
        facts = steps[[t.startswith("bake facts") for t in titles].index(True)]
        self.assertLess(steps.index(edges), steps.index(facts))
        self.assertIn("--front-stairs=%s" % recipe.front_stairs_file(work), edges[1])
        self.assertIn("MUME_WORLD_FINE=%s" % os.path.dirname(recipe.front_stairs_file(work)), facts[1])

    def test_the_land_bake_is_given_the_front_stairs(self):
        argv = recipe.command("release-land", MAP, "/o", arda="/a", settle="/s", census="/c", edges="/w/edges.json.gz",
                              front_stairs="/w/no_land/front_stairs.json")
        self.assertEqual(argv[argv.index("--front-stairs") + 1], "/w/no_land/front_stairs.json")


class Shipped(unittest.TestCase):
    def test_each_stage_holds_the_front_stairs_it_was_given_and_none_it_was_not(self):
        import world_bake
        with tempfile.TemporaryDirectory() as tmp:
            given = os.path.join(tmp, "given.json")
            with open(given, "w") as handle:
                json.dump({"schema": 1, "rooms": STAIRS}, handle)
            out = os.path.join(tmp, "out")
            os.makedirs(out)
            world_bake.hold_front_stairs(SimpleNamespace(front_stairs=given, out=out))
            self.assertEqual(read(os.path.join(out, "front_stairs.json")), read(given))
            world_bake.hold_front_stairs(SimpleNamespace(front_stairs=os.path.join(tmp, "none.json"), out=out))
            self.assertFalse(os.path.exists(os.path.join(out, "front_stairs.json")))


def bake_folder():
    return os.environ.get("MUME_WORLD_FINE") or os.path.join(ROOT, "data", "world")


SEATED = ("at", "support")


def under_its_seated_way_up(ends, record):
    up = (ends.get(record.get("far")) or {}).get("up") or {}
    return record.get("placed_by") == "linked" and bool(up.get("shell_cut")) and up.get("at", [])[:2] == record.get("at", [])[:2]


class OneAnswer(unittest.TestCase):
    def test_every_front_room_has_way_records_equal_to_the_file(self):
        folder = bake_folder()
        stairs_path, ways_path = os.path.join(folder, "front_stairs.json"), os.path.join(folder, "ways.json.gz")
        if not (os.path.exists(stairs_path) and os.path.exists(ways_path)):
            self.skipTest("%s holds no front_stairs.json and ways.json.gz" % folder)
        with open(stairs_path) as handle:
            stairs = json.load(handle)["rooms"]
        with gzip.open(ways_path, "rt", encoding="utf-8") as handle:
            ends = json.load(handle)["ends"]
        parted = []
        for room, own in sorted(stairs.items()):
            for direction, entry in sorted(own.items()):
                record = (ends.get(room) or {}).get(direction)
                if record is None or any(record.get(field) != value for field, value in entry.items() if field not in SEATED):
                    parted.append("%s:%s" % (room, direction))
                elif record.get("at") != entry.get("at") and not under_its_seated_way_up(ends, record):
                    parted.append("%s:%s" % (room, direction))
        self.assertEqual(parted, [], "front stairs whose way records part from the file, but where the cave shell seated the way up a linked way down stands under")


if __name__ == "__main__":
    unittest.main()
