"""The ways step on stage 1's land (release step 6w, bake/ways/land_ways.py): the way ends decided in Python on the land's layout are put
as pieces (way_end per room, way_side per edge key), every later reader takes them from the store, and no records file passes between
steps.

    python3 -m unittest tests.test_land_ways
"""
import gzip
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared.store import Store  # noqa: E402
from bake.ways import land_ways, way_pieces, way_records  # noqa: E402


class Catalogue:
    def __init__(self, exits):
        self.rooms = {rid: {} for rid in exits}
        self._exits = exits

    def exits_of(self, rid):
        return self._exits[rid]


class World:
    def __init__(self, exits):
        self.catalogue = Catalogue(exits)


class Ways:
    def __init__(self, exits):
        self.w = World(exits)


def end(**fields):
    return dict({"at": [0.0, 0.0], "way": "ladder", "far": "2", "placed_by": "default"}, **fields)


def store_of(test):
    folder = tempfile.TemporaryDirectory()
    test.addCleanup(folder.cleanup)
    store = Store(os.path.join(folder.name, "pieces.sqlite"))
    test.addCleanup(store.close)
    return store, folder.name


def put(store, ends, sides):
    with store.tx() as tx:
        way_pieces.put(tx, json.loads(json.dumps(ends)), sides)
    return [(kind, key) for kind, key in store.db.execute("SELECT kind, key FROM journal ORDER BY seq, kind, key")]


class LandWays(unittest.TestCase):
    def test_the_side_rows_lose_their_prose(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        path = os.path.join(folder.name, "edges_land.json.gz")
        with gzip.open(path, "wt", encoding="utf-8") as handle:
            json.dump({"sides": {"schema": 1, "rows": {"1:up|2:down": {"kind": "open", "by": "why", "disagree": ["x"], "faces": {}}}}}, handle)
        self.assertEqual(land_ways.sides_of(path), {"1:up|2:down": {"kind": "open", "faces": {}}})

    def test_an_end_where_the_room_has_no_exit_refuses_the_step(self):
        ways = Ways({"1": {"up": "2"}})
        with self.assertRaises(land_ways.Refused):
            land_ways.checked(ways, {"1": {"down": end()}}, say=lambda _m: None)

    def test_an_end_with_no_spot_refuses_the_step(self):
        ways = Ways({"1": {"up": "2"}})
        with self.assertRaises(land_ways.Refused):
            land_ways.checked(ways, {"1": {"up": end(at=[0.0])}}, say=lambda _m: None)

    def test_ways_down_on_no_plate_refuse_only_past_the_ratchet(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        os.makedirs(os.path.join(folder.name, "tests"))
        with open(os.path.join(folder.name, "tests", "way_plate_ratchet.json"), "w", encoding="utf-8") as handle:
            json.dump({"most": {"plate_nowhere": 1}}, handle)
        ways = Ways({"1": {"down": "2"}, "3": {"down": "4"}})
        one = {"1": {"down": end(plate_fit="nowhere")}}
        said = []
        self.assertEqual(land_ways.checked(ways, one, said.append, folder.name), one)
        self.assertEqual(len(said), 1)
        with self.assertRaises(land_ways.Refused):
            land_ways.checked(ways, dict(one, **{"3": {"down": end(plate_fit="nowhere", far="4")}}), lambda _m: None, folder.name)

    def test_the_readers_take_the_ends_from_the_pieces(self):
        store, _folder = store_of(self)
        ends = {"1": {"up": end()}, "2": {"down": end(far="1", way="hole")}}
        put(store, ends, {"1:up|2:down": {"kind": "open"}})
        doc = way_records.taken(None, store)
        self.assertEqual(doc["ends"], ends)
        self.assertEqual(way_records.sides(doc), {"1:up|2:down": {"kind": "open"}})

    def test_an_unchanged_room_writes_no_piece_and_a_gone_room_takes_its_own(self):
        store, _folder = store_of(self)
        ends = {"1": {"up": end()}, "2": {"down": end(far="1", way="hole")}}
        first = put(store, ends, {"1:up|2:down": {"kind": "open"}})
        self.assertEqual(put(store, ends, {"1:up|2:down": {"kind": "open"}}), first)
        again = put(store, {"1": {"up": end(at=[0.5, 0.0])}}, {"1:up|2:down": {"kind": "open"}})
        self.assertEqual(sorted(again[len(first):]), [(way_pieces.END, "1"), (way_pieces.END, "2")])
        self.assertEqual(store.reader().keys(way_pieces.END), ["1"])

    def test_a_given_file_wins_over_the_pieces(self):
        store, folder = store_of(self)
        put(store, {"1": {"up": end()}}, {})
        given = os.path.join(folder, "given.json.gz")
        with gzip.open(given, "wt", encoding="utf-8") as handle:
            json.dump({"schema": 1, "ends": {"5": {"up": end(far="6")}}, "sides": {"rows": {}}}, handle)
        self.assertEqual(sorted(way_records.base(given, store.reader())["ends"]), ["5"])
        self.assertEqual(sorted(way_records.base(None, store.reader())["ends"]), ["1"])

    def test_the_godot_run_writes_no_records_file(self):
        argv = land_ways.command("map", "land", "shell.json", "edges.json.gz", "home/layout.emit", "people.json", "ledges.json")
        self.assertFalse([w for w in argv if w.startswith("--out=")])
        self.assertIn("--emit=home/layout.emit", argv)


if __name__ == "__main__":
    unittest.main()
