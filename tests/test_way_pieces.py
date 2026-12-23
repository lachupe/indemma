"""The way facts as pieces (the ways port, slice store; the user 2026-12-11: "The pythin scripts must be writing directly into store"): every
Python writer of a way fact puts its own per-room kind, one writer a kind, read-on-write; the game's ways.json.gz is written by
bake/ways/way_export.py alone, from the way bake's file and the pieces laid over it (bake/ways/way_records.py taken()).

    python3 -m unittest tests.test_way_pieces
"""
import copy
import gzip
import json
import os
import re
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.edge_land import side_way_pieces  # noqa: E402
from bake.shared.store import Store  # noqa: E402
from bake.verification import way_rules  # noqa: E402
from bake.ways import gate_pieces, seat_pieces, way_encode, way_pieces, shell_pieces, wall_pieces, way_export, way_records  # noqa: E402

WRITERS = {way_pieces: way_pieces.KINDS, side_way_pieces: (side_way_pieces.KIND,), gate_pieces: (gate_pieces.KIND,), wall_pieces: (wall_pieces.KIND,), shell_pieces: shell_pieces.KINDS, seat_pieces: seat_pieces.KINDS}


def face(room, frame, side, at):
    return {"room": room, "frame": frame, "dir": side, "far": "", "window": {"at": at, "width": 1.2, "height": 2.2, "depth": 0.3}}


def world():
    ends = {
        "1": {"up": {"at": [0.1, 0.2], "facing": 0.0, "size": [1.0, 2.0], "way": "ladder", "placed_by": "default", "far": "2", "reach": 4.0,
                     "floor_rise": 0.0, "support": {"normal": [1.0, 0.0]}, "arrow_off": [0.0, 0.5]},
              "down": {"at": [0.0, 0.0], "facing": 90.0, "size": [1.0, 1.0], "way": "steps", "placed_by": "ground", "ground": True, "far": "4"}},
        "2": {"down": {"at": [0.1, 0.2], "facing": 0.0, "size": [1.0, 2.0], "way": "hole", "placed_by": "linked", "far": "1",
                       "support": {"normal": [1.0, 0.0]}, "arrow_off": [0.0, 0.1], "arrive_off": [0.2, 0.2]}},
        "3": {"up": {"at": [-0.3, 0.3], "facing": 180.0, "size": [1.0, 2.0], "way": "stairs", "placed_by": "default", "far": "5", "footprint": [1, 2, 3, 4]}},
        "4": {"up": {"at": [0.0, 0.0], "facing": 270.0, "size": [1.0, 1.0], "way": "steps", "placed_by": "ground", "ground": True, "far": "1"}},
    }
    rows = {
        "1:east|6:west": {"key": "1:east|6:west", "drawer": "way_object", "kind": "door", "leaf": {"kind": "door", "hinge": "a", "size": [1.2, 2.2]},
                          "faces": {"a": face("1", "world", "east", [0.5, 0.0]), "b": face("6", "space:g", "west", [-0.5, 0.0])}},
        "3:north|7:south": {"key": "3:north|7:south", "drawer": "way_object", "kind": "open",
                            "faces": {"a": face("3", "space:c", "north", [0.0, 0.5]), "b": face("7", "space:c", "south", [0.0, -0.5])}},
        "2:west|8:east": {"key": "2:west|8:east", "drawer": "kit", "kind": "open",
                          "faces": {"a": face("2", "space:c", "west", [-0.5, 0.1]), "b": face("8", "space:c", "east", [0.5, 0.1])}},
    }
    return {"schema": way_records.SCHEMA, "tool": "bake/ways/land_ways.py", "ends": ends, "sides": {"rows": rows, "schema": way_records.SCHEMA}}


SOCKETS = [{"space": "space:g", "enclosure": {"kind": "palisade", "gates": [{"room": "1"}]}}]
ANSWERS = {"1:east|6:west": {"faces": {"a": {"wall": "kit", "depth": 0.6, "flanks": [0.4, 0.5]}, "b": {"wall": "land", "depth": 1.2}}, "hinge": "b"},
           "3:north|7:south": {"faces": {"a": {"wall": "none", "depth": 0.0}, "b": {"wall": "course:drystone_wall", "depth": 0.6}}, "hinge": None}}
SEATED = {("1", "up"): {"at": (0.25, 0.3), "hidden": False, "support": {"normal": (0.0, 1.0)}, "stays": False, "floor_rise": 0.37},
          ("3", "up"): {"at": (-0.3, 0.3), "hidden": True, "support": None, "stays": True, "floor_rise": 0.0, "arrow_off": (0.11, 0.2)}}
WIDTHS = {("3:north|7:south", "a"): 1.734, ("2:west|8:east", "b"): 2.1}
CROSSINGS = {("3", "north"): (0.12, 0.5), ("2", "west"): (-0.5, 0.1)}
SEAT_DOC = {"schema": 1, "ends": {"1": {"down": {"at": [0.05, 0.0], "way": "ledge", "ground": True, "far": "4"}},
                                  "4": {"up": {"at": [0.0, 0.1], "way": "ledge", "ground": True, "far": "1"}}},
            "heights": {"1": {"up": {"reach": 4.4, "reach_by": "pair", "foot_by": "plane"}}, "2": {"down": {"reach": 4.4, "reach_by": "pair"}}}}


def old_assembly(base):
    doc = way_records.plain(copy.deepcopy(base))
    way_records.ring_gates(doc, SOCKETS)
    way_records.walled(doc, json.loads(json.dumps(ANSWERS)))
    way_records.set_shell(doc, copy.deepcopy(SEATED))
    way_records.set_shell_windows(doc, WIDTHS)
    way_records.set_shell_crossings(doc, CROSSINGS)
    way_encode.set_shell_arrivals(doc)
    for k, room in SEAT_DOC["ends"].items():
        for d, end in room.items():
            doc["ends"][k][d] = copy.deepcopy(end)
    way_records.put_heights(doc, copy.deepcopy(SEAT_DOC["heights"]))
    return json.dumps(doc, separators=(",", ":"), sort_keys=True)


class Folder:
    def __init__(self, test, base=None):
        tmp = tempfile.TemporaryDirectory()
        test.addCleanup(tmp.cleanup)
        self.dir = tmp.name
        self.base = base or world()
        self.seated = os.path.join(self.dir, "seated.json.gz")
        self.world = os.path.join(self.dir, "world")
        os.makedirs(self.world)
        with gzip.open(self.seated, "wt", encoding="utf-8") as handle:
            json.dump(SEAT_DOC, handle)
        self.store = Store(os.path.join(self.dir, "pieces.sqlite"))
        test.addCleanup(self.store.close)

    def bake(self, answers=ANSWERS, seated=SEATED, widths=WIDTHS, crossings=CROSSINGS):
        moved = {}
        with self.store.tx() as tx:
            way_pieces.put(tx, copy.deepcopy(self.base["ends"]))
            tx.set_step(way_pieces.BY, "ran")
            side_way_pieces.put(tx, copy.deepcopy(self.base["sides"]["rows"]))
            tx.set_step(side_way_pieces.BY, "ran")
        gate_pieces.step(self.store, copy.deepcopy(SOCKETS), say=lambda _m: None)
        with self.store.tx() as tx:
            wall_pieces.put(tx, json.loads(json.dumps(answers)))
            shell_pieces.put(tx, seated, widths, crossings)
        given = way_records.read(self.seated)
        shell = way_records.taken(self.store, "shell")
        with self.store.tx() as tx:
            seat_pieces.put(tx, shell["ends"], seat_pieces.Seated(given["ends"], given["heights"], set(), {}))
        return moved

    def journal(self):
        return [tuple(r) for r in self.store.db.execute("SELECT seq, kind, key FROM journal ORDER BY seq, kind, key")]


class Pieces(unittest.TestCase):
    def test_each_kind_has_one_writer(self):
        kinds = [k for owned in WRITERS.values() for k in owned]
        self.assertEqual(len(kinds), len(set(kinds)), "a kind declared by two writers")
        for base, _dirs, files in os.walk(os.path.join(ROOT, "bake")):
            for name in files:
                if not name.endswith(".py"):
                    continue
                path = os.path.join(base, name)
                rel = os.path.relpath(path, ROOT)
                with open(path, encoding="utf-8") as handle:
                    text = handle.read()
                for kind in kinds:
                    owner = next(m for m, owned in WRITERS.items() if kind in owned)
                    if rel != os.path.relpath(os.path.realpath(owner.__file__), ROOT):
                        self.assertFalse('"%s"' % kind in text, "%s names %s, the kind of %s" % (rel, kind, owner.__name__))
        bys = [m.BY for m in WRITERS]
        self.assertEqual(len(bys), len(set(bys)), "two writers under one name")

    def test_the_export_equals_the_old_assembly(self):
        folder = Folder(self)
        folder.bake()
        out = way_export.export(folder.store, way_records.path_in(folder.world), say=lambda _m: None)
        with gzip.open(out, "rt", encoding="utf-8") as handle:
            self.assertEqual(handle.read(), old_assembly(world()))

    def test_a_way_the_shell_moves_into_its_room_says_where_its_traveller_arrives(self):
        def climb(at, facing):
            return {"at": at, "facing": facing, "size": [2.2, 1.3], "way": "climb", "placed_by": "shell", "shell_linked": True, "shell_rule": True}
        outside = way_encode.encode("down", climb([-16.9, 0.0], 270.0))
        inside = way_encode.encode("up", climb([4.0, 4.0], 270.0))
        self.assertNotIn("arrive_off", outside)
        doc = {"ends": {"1": {"down": outside, "up": inside}}}
        way_records.set_shell(doc, {("1", "down"): {"at": (-4.45, 0.0), "arrow_off": (0.9, 0.0), "hidden": False, "stays": False},
                                    ("1", "up"): {"at": (2.4, -3.9), "arrow_off": (-0.9, 0.0), "hidden": False, "stays": False, "floor_rise": 0.0}})
        way_encode.set_shell_arrivals(doc)
        self.assertEqual(way_rules.arrive_faults(doc["ends"]), [])
        for end in doc["ends"]["1"].values():
            self.assertEqual([type(value) for value in end["arrive_off"]], [float, float])

    def test_a_map_with_no_vertical_way_still_has_its_records(self):
        base = world()
        base["ends"] = {}
        folder = Folder(self, base)
        with folder.store.tx() as tx:
            way_pieces.put(tx, {})
            side_way_pieces.put(tx, copy.deepcopy(base["sides"]["rows"]))
            tx.set_step(way_pieces.BY, "ran")
        doc = way_records.taken(folder.store)
        self.assertIsNotNone(doc, "the way bake ran: its records are the store's, never another map's")
        self.assertEqual(doc["ends"], {})
        self.assertEqual(sorted(doc["sides"]["rows"]), sorted(base["sides"]["rows"]))

    def test_a_store_the_way_bake_never_ran_in_holds_no_records(self):
        store = Store(os.path.join(Folder(self).dir, "empty.sqlite"))
        self.addCleanup(store.close)
        self.assertIsNone(way_pieces.doc(store.reader(), way_records.SCHEMA))

    def test_an_unchanged_room_writes_no_piece(self):
        folder = Folder(self)
        folder.bake()
        before = folder.journal()
        folder.bake()
        self.assertEqual(folder.journal(), before)

    def test_one_rooms_edit_changes_only_that_rooms_pieces(self):
        folder = Folder(self)
        folder.bake()
        before = folder.journal()
        seated = dict(SEATED)
        seated[("1", "up")] = dict(SEATED[("1", "up")], at=(0.3, 0.3))
        answers = copy.deepcopy(ANSWERS)
        answers["3:north|7:south"]["faces"]["a"]["depth"] = 0.1
        folder.bake(answers=answers, seated=seated)
        moved = [(kind, key) for _seq, kind, key in folder.journal()[len(before):]]
        self.assertEqual(sorted(moved), [(shell_pieces.SEAT, "1"), (wall_pieces.KIND, "3:north|7:south")])

    def test_a_room_gone_takes_its_pieces(self):
        folder = Folder(self)
        folder.bake()
        widths = {k: v for k, v in WIDTHS.items() if k[0] != "2:west|8:east"}
        folder.bake(widths=widths)
        self.assertNotIn("2:west|8:east", folder.store.reader().keys(shell_pieces.WINDOW))

    def test_no_python_step_writes_the_records_file_but_the_export(self):
        old = re.compile(r"\b(stamp_walls|seat_ground|take_in|walls_in|way_walls)\b|way_records\.write\(")
        writes = re.compile(r"\bgzip_writer\b|\bwrite_twin\(")
        found = []
        for top in ("bake", "tools"):
            for base, _dirs, files in os.walk(os.path.join(ROOT, top)):
                for name in files:
                    if not name.endswith(".py"):
                        continue
                    path = os.path.join(base, name)
                    rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
                    with open(path, encoding="utf-8") as handle:
                        text = handle.read()
                    if old.search(text):
                        found.append(rel)
                    if rel != "bake/ways/way_export.py" and "way_records" in text and writes.search(text) and "path_in(" in text:
                        found.append(rel)
        self.assertEqual(found, [])

    def test_gates_follow_side_and_socket_removals_without_loading_all_ways(self):
        from unittest.mock import patch
        from bake.shared.store import Tx
        folder = Folder(self)
        folder.bake()
        key, = folder.store.reader().keys(gate_pieces.KIND)
        def check(sockets):
            expected = way_records.gated_rows(way_records.base(folder.store.reader()), sockets)
            with patch.object(Tx, "all", side_effect=AssertionError), patch.object(Tx, "keys", side_effect=AssertionError):
                gate_pieces.step(folder.store, sockets)
            self.assertEqual(folder.store.reader().all(gate_pieces.KIND), expected)
        check([])
        check(SOCKETS)
        with folder.store.tx() as tx:
            tx.remove(side_way_pieces.KIND, key, side_way_pieces.BY)
        check(SOCKETS)
        with folder.store.tx() as tx:
            tx.put(side_way_pieces.KIND, key, folder.base["sides"]["rows"][key], side_way_pieces.BY)
        check(SOCKETS)

    def test_the_gates_need_the_ways_through_the_sides(self):
        folder = Folder(self)
        with self.assertRaises(way_records.NoWayBake):
            gate_pieces.step(folder.store, copy.deepcopy(SOCKETS), say=lambda _m: None)
        folder.bake()
        before = folder.store.reader().all(gate_pieces.KIND)
        self.assertTrue(before)
        with folder.store.tx() as tx:
            tx.forget([side_way_pieces.BY])
        with self.assertRaises(way_records.NoWayBake):
            gate_pieces.step(folder.store, copy.deepcopy(SOCKETS), say=lambda _m: None)
        self.assertEqual(folder.store.reader().all(gate_pieces.KIND), before)

    def test_the_shell_reads_no_records_only_where_no_store_is_named(self):
        folder = Folder(self)
        self.assertIsNone(way_records.shell_input(None))
        with self.assertRaises(way_records.NoWayBake):
            way_records.shell_input(folder.store.path)


if __name__ == "__main__":
    unittest.main()
