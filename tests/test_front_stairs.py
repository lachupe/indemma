"""The front stairs (FEAT.517 S4b, fact way.front_stair): the placed ways of every space's front room and entrance entered up or down,
decided once by the layout step with no land (bake/layout_rooms/front_stairs.py made()), exported by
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


class EdgesWriteNone(unittest.TestCase):
    def run_edges(self, tmp, store):
        edges_test.run(store, edges_test.inputs(os.path.join(tmp, "inputs")))

    def kinds(self, store_path):
        store = Store(store_path)
        try:
            return {(kind, by) for kind, by in store.db.execute("SELECT DISTINCT kind, by FROM piece WHERE hash IS NOT NULL")}
        finally:
            store.close()

    def test_the_edge_step_writes_no_front_stairs_file_and_puts_no_stair_piece(self):
        with tempfile.TemporaryDirectory() as tmp:
            given = edges_test.inputs(os.path.join(tmp, "inputs"))
            store = os.path.join(tmp, "s.sqlite")
            before = set(os.listdir(tmp))
            edges_test.run(store, given)
            self.assertEqual(set(os.listdir(tmp)) - before, {"s.sqlite"})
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


class Recipe(unittest.TestCase):
    def test_the_layout_step_writes_the_front_stairs_and_the_edges_name_none(self):
        work = "/w"
        steps = recipe.inputs(MAP, work)
        titles = [title for _, title, _ in steps]
        layout = steps[[t.startswith("rooms layout") for t in titles].index(True)]
        self.assertIn("--front-stairs=%s" % recipe.step_file(work, "3l", "front_stairs.json"), layout[2])
        self.assertFalse(any(word.startswith("--people") for word in layout[2]), layout[2])
        words = steps[[t.startswith("edges") for t in titles].index(True)][2]
        self.assertFalse(any(word.startswith(("MUME_WORLD_FINE=", "--front-stairs")) for word in words), words)

    def test_the_layout_step_takes_the_recipes_words(self):
        argv = [a for _, t, a in recipe.inputs(MAP, "/w") if t.startswith("rooms layout")][0]
        self.assertEqual(argv[:3], ["python3", "-m", "bake.layout_rooms.transform_layout_rooms"])
        taken = transform_layout_rooms.words(argv[3:])
        self.assertEqual((taken.front_stairs, taken.map), (recipe.step_file("/w", "3l", "front_stairs.json"), MAP))

    def test_the_layout_step_refuses_a_run_without_front_stairs_or_people_pieces(self):
        from bake.people import people_pieces
        with self.assertRaises(SystemExit), contextlib.redirect_stderr(io.StringIO()):
            transform_layout_rooms.words(["--map=" + MAP])
        with tempfile.TemporaryDirectory() as tmp:
            store = Store(os.path.join(tmp, "s.sqlite"))
            try:
                with self.assertRaises(people_pieces.NoPeople):
                    people_pieces.doc_of(store.reader())
            finally:
                store.close()

    def test_the_steps_declare_their_folders(self):
        self.assertIn(("store", "people"), recipe.RELEASE_STEPS["3l"].reads)
        self.assertNotIn(("2p", "people.json"), recipe.RELEASE_STEPS["3l"].reads)
        for tag in ("5", "7"):
            self.assertIn(("store", "layout_room"), recipe.RELEASE_STEPS[tag].reads, tag)
            self.assertIn(("store", "room_fact"), recipe.RELEASE_STEPS[tag].reads, tag)
        self.assertIn("rooms.var", recipe.RELEASE_STEPS["3r"].writes)
        self.assertIn("front_stairs.var", recipe.RELEASE_STEPS["3l"].writes)

    def test_the_room_facts_step_refuses_a_run_without_its_out(self):
        from bake.rooms import transform_rooms
        with self.assertRaises(SystemExit), contextlib.redirect_stderr(io.StringIO()):
            transform_rooms.main(["--map=" + MAP])


class Read(unittest.TestCase):
    def test_the_bake_reads_the_front_stairs_as_the_layout_steps_pieces_and_copies_none(self):
        from bake import world_bake
        for flag in ("--people=/p", "--front-stairs=/f"):
            with contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit):
                world_bake.argument_parser().parse_args([flag])
        self.assertNotIn("front_stairs.json", recipe.RELEASE_STEPS["5"].writes + recipe.RELEASE_STEPS["7"].writes)
        self.assertIn(("store", "layout_stair"), recipe.RELEASE_STEPS["5"].reads)


def bake_folder():
    return os.environ.get("MUME_WORLD_FINE") or os.path.join(ROOT, "data", "world")


SEATED = ("arrow_off", "arrive_off")


class InsideBlockAndArrival(unittest.TestCase):
    def in_block(self, box, dims):
        from bake.shared import grid, plate_rim
        half_x = dims[0] * grid.CELL_UNITS * 0.5 + 0.001
        half_y = dims[1] * grid.CELL_UNITS * 0.5 + 0.001
        return (box is not None and (box[2] != 0.0 or box[3] != 0.0)
                and box[0] - plate_rim.HOLE_MARGIN >= -half_x and box[0] + box[2] + plate_rim.HOLE_MARGIN <= half_x
                and box[1] - plate_rim.HOLE_MARGIN >= -half_y and box[1] + box[3] + plate_rim.HOLE_MARGIN <= half_y)

    def check_arrival(self, record, direction):
        import math
        from bake.shared import grid
        from bake.ways import way_encode
        off = record.get(way_encode.ARRIVE_OFF) or []
        self.assertEqual(len(off), 2, record)
        arrive = (float(off[0]), float(off[1]))
        mouth = (float(record["arrow_off"][0]), float(record["arrow_off"][1]))
        self.assertLessEqual(math.hypot(arrive[0] - mouth[0], arrive[1] - mouth[1]), way_encode.ARRIVE_MOST + 0.01)
        for key in (("footprint_off", "opening_off") if direction == "down" else ("footprint_off",)):
            box = record[key]
            in_box = float(box[0]) <= arrive[0] < float(box[2]) and float(box[1]) <= arrive[1] < float(box[3])
            self.assertFalse(in_box, (direction, key, arrive, box))
        at_x = float(record["at"][0]) + arrive[0]
        at_y = float(record["at"][1]) + arrive[1]
        self.assertLessEqual(max(abs(at_x), abs(at_y)), grid.CELL_UNITS * 0.5)

    def test_default_front_stair_moves_footing_margin_inside_block_and_has_valid_arrival(self):
        from bake.layout_rooms import front_stairs
        from bake.shared import plate_rim
        from bake.ways import way_encode, way_records
        cases = (
            ("up", [5.6, 4.5], (1.0, 1.0), 1.0),
            ("down", [-5.6, -4.5], (1.0, 1.0), 1.0),
            ("up", [7.2, 4.5], (2.0, 1.0), 1.0),
            ("down", [-7.0, 6.5], (1.0, 2.0), 0.7),
        )
        for direction, at, dims, scale in cases:
            spot = way_encode.encode(direction, {"at": at, "facing": 0.0 if direction == "up" else 180.0,
                                                 "way": "stairs", "placed_by": "default"})
            self.check_arrival(spot, direction)
            moved = front_stairs.inside_block(spot, direction, dims, scale, plate_rim.HOLE_MARGIN)
            self.assertTrue(self.in_block(way_records.stand_box(moved, direction, dims, scale), dims),
                            (direction, at, moved["at"], dims))

    def test_default_stair_with_tree_support_moves_inward_with_support(self):
        from bake.layout_rooms import front_stairs
        from bake.shared import plate_rim
        from bake.ways import way_encode, way_records
        tree = way_encode.encode("up", {"at": [5.6, 4.5], "facing": 0.0, "way": "ladder", "placed_by": "default",
                                        "support": {"kind": "tree", "of": "the tree the room stands up in"}})
        climbed = front_stairs.inside_block(tree, "up", (1.0, 1.0), 1.0, plate_rim.HOLE_MARGIN)
        self.assertTrue(self.in_block(way_records.stand_box(climbed, "up", (1.0, 1.0), 1.0), (1.0, 1.0)))
        self.assertEqual(climbed["support"], tree["support"])

    def test_default_stair_at_a_face_keeps_its_spot(self):
        from bake.layout_rooms import front_stairs
        from bake.shared import plate_rim
        from bake.ways import way_encode, way_records
        face = way_encode.encode("up", {"at": [5.6, 4.5], "facing": 0.0, "way": "climb", "placed_by": "default",
                                        "support": {"kind": "face", "at": [8.0, 4.5], "normal": [-1.0, 0.0], "side": 1}})
        self.assertTrue(way_records.at_a_face(face))
        self.assertEqual(front_stairs.inside_block(face, "up", (1.0, 1.0), 1.0, plate_rim.HOLE_MARGIN)["at"], face["at"])

    def test_hand_stair_keeps_its_spot(self):
        from bake.layout_rooms import front_stairs
        from bake.shared import plate_rim
        from bake.ways import way_encode
        hand = way_encode.encode("up", {"at": [5.6, 4.5], "facing": 0.0, "way": "stairs", "by_hand": True})
        self.assertEqual(front_stairs.inside_block(hand, "up", (1.0, 1.0), 1.0, plate_rim.HOLE_MARGIN)["at"], hand["at"])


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
