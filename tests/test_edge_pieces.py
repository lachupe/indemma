"""The edge table as pieces (bake/edges/edge_pieces.py, FEAT.516, ADR 0257), on made-up tables: table_of(split(T)) has T's text byte for byte, for the
base table and after every scripted edit (an edge's value changes, an edge removed, one inserted mid-order, a pair re-keyed into a
one-face record plus a new pair, a door removed while its edge stays, a frame added or renamed, a room into and out of `world`, a model
added). Piece keys are room keys (`mume:` and `mm:` both), and an id with no room key stops the split. Other edge tests import the
made-up table and its edits from this module.

    python3 -m unittest tests.test_edge_pieces
"""
import copy
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.edges import edge_pieces as ep  # noqa: E402
from bake.shared import room_ids  # noqa: E402
from bake.shared.store import Store, canon, load  # noqa: E402

# MMapper id -> room key: rooms 1-4 have a server id, room 5 has none (`mm:`)
KEYS = {1: "mume:101", 2: "mume:102", 3: "mume:103", 4: "mume:104", 5: "mm:5"}


def edge(a, dir_a, b=None, dir_b=None, kind="open", **more):
    record = {"a": str(a), "dir_a": dir_a, "kind": kind, "kind_by": "made up", "passage": "level", "closure_a": {"kind": "none", "x": 0.25}}
    if b is not None:
        record.update(b=str(b), dir_b=dir_b, closure_b={"kind": "none"})
    record["key"] = "%s:%s|%s" % (a, dir_a, "%s:%s" % (b, dir_b) if b is not None else "")
    record.update(more)
    return record


def row(record):
    return {"drawer": "way_object", "key": record["key"], "kind": record["kind"], "faces": {"a": {"room": record["a"], "window": {"at": [8.0, -4.0]}}}}


def base_table():
    edges = [edge(2, "north", 3, "south"), edge(1, "east", 2, "west", kind="opening"), edge(3, "east", kind="closed"),
             edge(5, "west", 1, "east", kind="closed"), edge(4, "up", 1, "down", kind="vertical"), edge(5, "north", one_way=True, far="4")]
    table = {"schema": 1, "rooms": 5, "edges": edges,
             "doors": {"1:east": {"leaf": "plank", "size": 1.0, "flags": ["DOOR"]}, "2:west": {"leaf": "plank", "size": 1.0}},
             "exit_doors": {"1:east": {"secret": True, "seamless": False, "delayed": False, "label": "◇ slab"}},
             "unplaced": [{"room": "3", "dir": "unknown", "to": ["1"]}], "kit_table": {"cut_rock": {"wall": "res://x.glb"}},
             "frames": {"space:hall": {"kind": "space", "rooms": {"1": [0.5, 1.5], "2": [1.5, 1.5]}, "models": {}}},
             "world": {"4": [62.5, -67.5, 1.0, 1.0, 0, 1.0]}, "models": {"3": "res://hut.glb"}, "models_inside": ["3"],
             "houses": [{"rooms": ["3"], "plots": [], "model": "res://hut.glb", "front": {"room": "3", "dir": "east", "to": "", "door": False}}],
             "plots": [{"rooms": ["3"], "design": "hut"}],
             "shells": {"space:inn": {"model": "res://inn.glb", "rooms": ["1", "2"]}},
             "sides": {"schema": 2, "rows": {}}, "land_if": {}}
    for record in edges[:3]:
        table["sides"]["rows"][record["key"]] = row(record)
    return recount(table)


def recount(table):
    counts = {}
    for record in table["edges"]:
        counts[record["kind"]] = counts.get(record["kind"], 0) + 1
    table["counts"] = counts
    return table


def _value(t):
    t["edges"][0]["kind_by"] = "another rule"


def _removed(t):
    gone = t["edges"].pop(2)
    t["sides"]["rows"].pop(gone["key"])


def _inserted(t):
    t["edges"].insert(2, edge(4, "south", 5, "north", kind="closed"))


def _rekeyed(t):
    """FIX.926's shape: the pair 5:west|1:east becomes the one-face record 5:west| plus a new pair 1:east|4:west."""
    t["edges"][3] = edge(5, "west", kind="closed")
    t["edges"].append(edge(1, "east", 4, "west", kind="opening"))


def _door_gone(t):
    """FIX.928's shape: a door removed while its edge stays."""
    t["doors"].pop("2:west")


def _frame_added(t):
    t["frames"]["space:cellar"] = {"kind": "space", "rooms": {"3": [0.5, 0.5]}, "models": {}}


def _frame_renamed(t):
    t["frames"]["space:great-hall"] = t["frames"].pop("space:hall")


def _into_world(t):
    t["world"]["5"] = [1.0, 2.0, 1.0, 1.0, 0, 1.0]


def _out_of_world(t):
    t["world"].pop("4")


def _model_added(t):
    t["models"]["5"] = "res://cottage.glb"      # on the `mm:` room


EDITS = {"value": _value, "removed": _removed, "inserted": _inserted, "rekeyed": _rekeyed, "door_gone": _door_gone,
         "frame_added": _frame_added, "frame_renamed": _frame_renamed, "into_world": _into_world, "out_of_world": _out_of_world,
         "model_added": _model_added}


def edited(name, table=None):
    t = copy.deepcopy(table or base_table())
    EDITS[name](t)
    return recount(t)


class EdgePiecesTest(unittest.TestCase):
    def test_round_trip_base_and_every_edit(self):
        for name in (None,) + tuple(EDITS):
            with self.subTest(edit=name):
                table = base_table() if name is None else edited(name)
                self.assertEqual(ep.text(ep.table_of(ep.split(table, KEYS), KEYS)), ep.text(table))

    def test_keys_are_room_keys(self):
        pieces = ep.split(base_table(), KEYS)
        self.assertIn(("edge", "mume:101:east|mume:102:west"), pieces)
        self.assertIn(("edge", "mm:5:north|"), pieces)
        self.assertIn(("edge", "mm:5:west|mume:101:east"), pieces)
        self.assertIn(("door", "mume:102:west"), pieces)
        self.assertIn(("side_row", "mume:102:north|mume:103:south"), pieces)
        self.assertIn(("world_moved", "mume:104"), pieces)
        self.assertIn(("model", "mume:103"), pieces)
        self.assertIn(("frame", "space:hall"), pieces)
        for kind, key in pieces:
            self.assertIn(kind, ep.KINDS)
            if kind not in (ep.TABLE, "frame"):
                self.assertFalse(key.split(":")[0].isdigit(), key)
        # the values keep the file's map ids (D5)
        self.assertEqual(pieces[("edge", "mume:101:east|mume:102:west")]["key"], "1:east|2:west")
        self.assertEqual(pieces[(ep.TABLE, "order")][0], "mume:102:north|mume:103:south")

    def test_an_id_with_no_room_key_stops(self):
        table = base_table()
        table["edges"].append(edge(9, "east", kind="closed"))
        with self.assertRaises(ep.NoRoomKey):
            ep.split(recount(table), KEYS)
        table = base_table()
        table["world"]["77"] = [0, 0, 1, 1, 0, 1]
        with self.assertRaises(ep.NoRoomKey):
            ep.split(table, KEYS)

    def test_two_map_ids_on_one_room_key_stop(self):
        keys = {**KEYS, 6: "mume:101"}                  # a server id twice on a map
        with self.assertRaises(ep.NoRoomKey):
            ep.split(base_table(), keys)
        with self.assertRaises(ep.NoRoomKey):
            ep.table_of(ep.split(base_table(), KEYS), keys)

    def test_not_the_steps_table_stops(self):
        table = base_table()
        del table["models_inside"]
        with self.assertRaises(ValueError):
            ep.split(table, KEYS)
        table = base_table()
        table["sides"]["rows"]["9:east|"] = {}
        with self.assertRaises(ValueError):
            ep.split(table, KEYS)

    def test_counts_are_no_piece(self):
        table = base_table()
        self.assertNotIn("counts", {key for _, key in ep.split(table, KEYS)})
        self.assertEqual(ep.table_of(ep.split(table, KEYS), KEYS)["counts"], {"open": 2, "opening": 1, "closed": 2, "vertical": 1})


CROSSED = {2: "mume:300", 9: "mume:200", 10: "mume:100"}


def crossed_table():
    """A table whose map ids, as text, stand in another order than its room keys, with a tuple and numbers JSON must keep apart."""
    edges = [edge(9, "east", 10, "west", kind="opening", window=(8.0, -0.0, 8), far_off=2 ** 70), edge(2, "up", 9, "down", kind="vertical"),
             edge(10, "north", kind="closed")]
    faces = [face for record in edges for face in record["key"].split("|") if face]
    table = {"schema": 1, "rooms": 3, "edges": edges, "doors": {face: {"size": 1.0, "leaf": "plank"} for face in faces},
             "exit_doors": {face: {"secret": True, "label": "\u25c7 slab"} for face in faces}, "unplaced": [], "kit_table": {"rock": {"wall": "w", "arch": "a"}},
             "frames": {"space:%s" % name: {"kind": "space", "rooms": {"9": [0.5, 1], "10": [1.5, 1]}} for name in "ba"},
             "world": {room: [1.0, 2, 1.0] for room in ("9", "2", "10")}, "models": {room: "hut" for room in ("9", "2", "10")}, "models_inside": ["9", "10"],
             "houses": [{"rooms": ["9"], "model": "hut"}], "plots": [{"rooms": ["9"], "design": "hut"}], "shells": {"space:b": {"rooms": ["9"], "model": "inn"}},
             "sides": {"schema": 2, "rows": {record["key"]: row(record) for record in edges}},
             "land_if": {record["key"]: {"questions": ["sea|2|0|1,1"], "if": [], "base": []} for record in edges}}
    return recount(table)


def shape(value):
    """`value` with the type of everything in it and the order of every dict."""
    if isinstance(value, dict):
        return dict, [(key, shape(item)) for key, item in value.items()]
    if isinstance(value, (list, tuple)):
        return type(value), [shape(item) for item in value]
    return type(value), repr(value)


def objects(value):
    if isinstance(value, (dict, list)):
        yield id(value)
        for item in value.values() if isinstance(value, dict) else value:
            yield from objects(item)


class FromTheStore(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.store = Store(os.path.join(folder.name, "pieces.sqlite"))
        self.addCleanup(self.store.close)
        with self.store.tx() as tx:
            for (kind, key), value in ep.split(crossed_table(), CROSSED).items():
                tx.put(kind, key, value, "edges")
            for room, key in CROSSED.items():
                tx.put(room_ids.KIND, key, {"map_id": room}, "ingest")

    def table(self):
        return ep.load_table(store_file=self.store.path)

    def test_a_store_without_the_maps_rooms_stops(self):
        with self.store.tx() as tx:
            for key in CROSSED.values():
                tx.remove(room_ids.KIND, key, "ingest")
        with self.assertRaises(room_ids.NoRooms):
            self.table()

    def test_the_table_is_the_one_its_text_gives_in_the_same_order(self):
        table = self.table()
        self.assertEqual(shape(table), shape(json.loads(ep.text(table))))
        self.assertEqual(ep.text(table), ep.text(crossed_table()))
        self.assertEqual(list(table["world"]), ["10", "2", "9"])

    def test_no_two_places_and_no_two_reads_share_an_object(self):
        first, second = self.table(), self.table()
        held = list(objects(first))
        self.assertEqual(len(held), len(set(held)))
        self.assertEqual(set(held) & set(objects(second)), set())

    def test_a_piece_gives_a_tuple_back_as_a_list_and_a_set_as_a_set(self):
        said = '"__set__" and "__tuple__"'
        self.assertEqual(shape(load(canon({"at": (1, (2.0,)), "said": said}))), shape({"at": [1, [2.0]], "said": said}))
        self.assertEqual(load(canon({"deep": [{"rooms": {"9", "10"}}]})), {"deep": [{"rooms": {"9", "10"}}]})


if __name__ == "__main__":
    unittest.main()
