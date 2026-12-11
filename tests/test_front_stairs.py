"""The front stairs (FEAT.517 S4b, fact way.front_stair): the placed ways of every space's front room and entrance entered up or down,
decided once by the layout step with no land (bake/steps/layout_rooms.gd front_stairs_of()), exported by
bake/layout_rooms/transform_layout_rooms.py as front_stairs.json where the recipe names it, copied into each stage's folder by the land bake (tools/world_bake.py), and read by every load with land through RoomLayout.placed_ways(). The ways step writes those rooms'
records as the file says: in a bake folder holding both files, every room of front_stairs.json has way records equal to its entry. A
front stair never moves (its spot is kept, bake/ways/way_records.py shell_spots()): only its arrow may part from the file, and only where
the cave shell seated it (`seated_by`). The edge step decides, puts and writes none: the pieces it put before the layout step took
the fact over are removed by its next run.

    python3 -m unittest tests.test_front_stairs
"""
# reads: world
import contextlib
import gzip
import io
import json
import os
import sys
import tempfile
import unittest
import unittest.mock
from types import SimpleNamespace

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT, HERE, os.path.join(ROOT, "tools"), os.path.join(ROOT, "bake")]
import test_transform_edges as edges_test  # noqa: E402
from bake import recipe
from bake.layout_rooms import transform_layout_rooms
from bake.edges import transform_edges
from bake.shared import manifest  # noqa: E402
from bake.shared.store import Store  # noqa: E402

MAP = "/m/map.xml"


def stair(at, name, far):
    return {"at": at, "facing": 0.0, "size": [4.3, 6.0], "way": "stairs", "placed_by": "default", "room_name": name, "far": far,
            "keep_spot": True, "place": {"at": at, "facing": 0.0}}


STAIRS = {"2": {"up": stair([5.6, 4.5], "Room 2", "3")}, "3": {"down": stair([-5.6, 4.5], "Room 3", "2")}}


def read(path):
    with open(path, "rb") as handle:
        return handle.read()


class EdgesWriteNone(unittest.TestCase):
    def run_edges(self, tmp, store):
        edges_test.run(store, edges_test.inputs(os.path.join(tmp, "inputs")), os.path.join(tmp, "out", "edges.json.gz"))

    def kinds(self, store_path):
        store = Store(store_path)
        try:
            return {(kind, by) for kind, by in store.db.execute("SELECT DISTINCT kind, by FROM piece WHERE hash IS NOT NULL")}
        finally:
            store.close()

    def test_the_edge_step_writes_no_front_stairs_file_and_puts_no_stair_piece(self):
        with tempfile.TemporaryDirectory() as tmp:
            store = os.path.join(tmp, "s.sqlite")
            self.run_edges(tmp, store)
            self.assertEqual(sorted(os.listdir(os.path.join(tmp, "out"))), ["edges.json.gz", "edges.var"])
            self.assertEqual([kind for kind, by in self.kinds(store) if "stair" in kind and by == transform_edges.NAME], [])

    def test_the_stair_pieces_the_edge_step_put_before_are_removed_by_its_next_run(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "s.sqlite")
            store = Store(path)
            try:
                with store.tx() as tx:
                    tx.put("front_stair", "k2", STAIRS["2"], transform_edges.NAME)
            finally:
                store.close()
            self.run_edges(tmp, path)
            self.assertNotIn(("front_stair", transform_edges.NAME), self.kinds(path))

    def test_the_layout_steps_kind_is_not_one_the_edge_step_ever_put(self):
        self.assertNotIn(transform_layout_rooms.STAIR, transform_edges.KINDS + transform_edges.RETIRED)


class StepKeys(unittest.TestCase):
    WRITER = "bake/ways/front_stairs.gd"

    def holds(self, scripts):
        return self.WRITER in manifest.godot_sums(scripts)

    def test_an_edit_of_the_writer_wakes_the_layout_step_and_not_the_edge_step(self):
        self.assertTrue(self.holds(manifest.GODOT_CODE["layout_rooms"]), "the layout step's key holds no %s" % self.WRITER)
        self.assertEqual(manifest.STEP_CODE["edges"].godot, (), "the edge step's key holds Godot scripts")

    def test_the_layout_steps_store_key_holds_the_writer(self):
        self.assertTrue(self.holds(manifest.STEP_CODE["layout_rooms"].godot), "the layout step's store key holds no %s" % self.WRITER)

    def test_needs_names_the_layout_step_for_an_edit_of_the_writer(self):
        from bake import needs
        sums = manifest.code_file_sums()
        keys = manifest.code_keys()
        old = {"code": dict(keys), "code_files": {step: dict(files) for step, files in sums.items()}, "inputs": {}, "knobs": {}}
        for step, files in old["code_files"].items():
            if self.WRITER in files:
                files[self.WRITER] = "an older sum"
                old["code"][step] = "an older key"
        woken = [step for step, _why in needs.differences(old, {"code": keys, "code_files": sums, "inputs": {}, "knobs": {}})]
        self.assertIn("layout_rooms", woken)
        self.assertNotIn("edges", woken)


class Recipe(unittest.TestCase):
    def test_the_layout_step_writes_the_front_stairs_and_the_edges_and_bake_facts_name_none(self):
        work = "/w"
        steps = recipe.inputs(MAP, work)
        titles = [title for _, title, _ in steps]
        layout = steps[[t.startswith("rooms layout") for t in titles].index(True)]
        self.assertIn("--front-stairs=%s" % recipe.step_file(work, "3l", "front_stairs.json"), layout[2])
        self.assertIn("--people=%s" % recipe.step_in(work, "3l", "people.json"), layout[2])
        for name in ("edges", "bake facts"):
            words = steps[[t.startswith(name) for t in titles].index(True)][2]
            self.assertFalse(any(word.startswith(("MUME_WORLD_FINE=", "--front-stairs")) for word in words), words)

    def test_the_layout_step_takes_the_recipes_words(self):
        argv = [a for _, t, a in recipe.inputs(MAP, "/w") if t.startswith("rooms layout")][0]
        self.assertEqual(argv[:3], ["python3", "-m", "bake.layout_rooms.transform_layout_rooms"])
        taken = transform_layout_rooms.words(argv[3:])
        self.assertEqual((taken.front_stairs, taken.people, taken.map), (recipe.step_file("/w", "3l", "front_stairs.json"), recipe.step_in("/w", "3l", "people.json"), MAP))

    def test_the_layout_step_refuses_a_run_without_the_people(self):
        with self.assertRaises(SystemExit), contextlib.redirect_stderr(io.StringIO()):
            transform_layout_rooms.words(["--map=" + MAP, "--front-stairs=/w/3l/out/front_stairs.json"])
        with self.assertRaises(SystemExit) as raised:
            transform_layout_rooms.main(["--map=" + MAP, "--people=/w/3l/in/people.json", "--front-stairs=/w/3l/out/front_stairs.json"])
        self.assertIn("is not a file", str(raised.exception))

    def test_the_steps_declare_their_folders(self):
        self.assertEqual(recipe.RELEASE_STEPS["3l"].reads[0], ("2p", "people.json"))
        self.assertEqual(recipe.RELEASE_STEPS["4"].reads, (("2p", "people.json"), ("2p", "people.var")))
        self.assertIn("rooms.var", recipe.RELEASE_STEPS["3r"].writes)
        self.assertIn("front_stairs.var", recipe.RELEASE_STEPS["3l"].writes)

    def test_the_room_facts_step_refuses_a_run_without_its_out(self):
        from bake.rooms import transform_rooms
        with self.assertRaises(SystemExit), contextlib.redirect_stderr(io.StringIO()):
            transform_rooms.main(["--map=" + MAP])

    def test_the_layout_producer_is_given_the_people(self):
        with tempfile.TemporaryDirectory() as tmp, unittest.mock.patch.dict(transform_layout_rooms.RUN, people="/w/people.json", overlay=None), \
                unittest.mock.patch.object(transform_layout_rooms, "_scratch", lambda name: os.path.join(tmp, name)):
            self.assertIn("--people=/w/people.json", transform_layout_rooms.producer("/m", "/e"))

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


SEATED = ("arrow_off", "arrive_off")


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
                elif any(record.get(field) != entry.get(field) for field in SEATED) and record.get("seated_by") != "shell":
                    parted.append("%s:%s" % (room, direction))
        self.assertEqual(parted, [], "front stairs whose way records part from the file in more than the arrow and arrival the cave shell seated")


if __name__ == "__main__":
    unittest.main()
