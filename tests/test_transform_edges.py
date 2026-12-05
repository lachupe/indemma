"""Transformer `edges` on the piece store (bake/transform_edges.py, FEAT.516, ADR 0257), on a made-up map and the made-up tables of
tests/test_edge_pieces.py standing for the producer's emit (no Godot): for each scripted edit, the incremental export (the edit run on the
base store) == the cold export (an empty store) == join(split()) of the edited table, byte for byte; the journal lists exactly the
pieces whose value changed, appeared or went; an equal run moves no seq; `mume:` and `mm:` rooms key right; an id with no room key
stops the step and a producer exit 1 or 75 stops it before the store: nothing put, no cursor moved, no file written. And principle 1
(ratchet 0): edges.json.gz is written by the step's export and the coarse marks' writer (bake/coarse_bodies.py) only; the rooms mode
(EdgeTable.patch(), touched_faces(), bake_edges.gd --rooms) and tools/edges_merge.py stay deleted; and the door re-bake stays retired
(the user, 2026-12-05: "Retire it"): no door patch path (door_rebake, DoorRebake, edge_patch, lay_patch, lay_refit, side_refit, a
door_patch file) comes back. A door edit takes effect at the next bake.

    python3 -m unittest tests.test_transform_edges
"""
import ast
import glob
import json
import os
import re
import shutil
import sys
import tempfile
import unittest
from unittest import mock

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT, HERE]
import test_edge_pieces as made  # noqa: E402
from test_transform_rules import write_inputs  # noqa: E402
from bake import edge_pieces, transform, transform_edges  # noqa: E402
from bake.store import Store, Tx  # noqa: E402

QUIET = lambda *a, **k: None    # noqa: E731
# the map of made.KEYS: rooms 1-4 served (mume:101-104), room 5 not (mm:5)
ROOMS = {i: ["10%d" % i if i < 5 else "", "Room %d" % i, "Bree", "FIELD", (i, 0, 0), {}] for i in range(1, 6)}


def run(store_path, inputs, table, out):
    """One edges run with `table` as the producer's emit; returns the export's bytes and the seq of the run."""
    emit = out + ".emit.gz"
    with open(emit, "wb") as handle:
        handle.write(edge_pieces.gz(edge_pieces.text(table)))
    store = Store(store_path)
    try:
        transform.run(transform_edges, store, inputs[0], out, inputs[1], inputs[2], say=QUIET, options={"emit_from": emit})
        seq = int(store.db.execute("SELECT value FROM meta WHERE name='seq'").fetchone()[0])
    finally:
        store.close()
    with open(out, "rb") as handle:
        return handle.read(), seq


def journal(store_path, seq):
    store = Store(store_path)
    try:
        return {(k, key) for k, key in store.db.execute("SELECT kind, key FROM journal WHERE seq=? AND by='edges'", (seq,))}
    finally:
        store.close()


def differing(a, b):
    pa, pb = edge_pieces.split(a, made.KEYS), edge_pieces.split(b, made.KEYS)
    return {k for k in set(pa) | set(pb) if edge_pieces.text(pa.get(k)) != edge_pieces.text(pb.get(k))}


class TransformEdges(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        cls.inputs = write_inputs(os.path.join(cls.tmp.name, "inputs"), ROOMS, {}, {})
        cls.store = os.path.join(cls.tmp.name, "base.sqlite")
        cls.base_bytes, _ = run(cls.store, cls.inputs, made.base_table(), os.path.join(cls.tmp.name, "base.json.gz"))

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def fresh(self, name):
        folder = os.path.join(self.tmp.name, name)
        os.makedirs(folder)
        return folder

    def test_cold_is_the_producers_bytes(self):
        self.assertEqual(self.base_bytes, edge_pieces.gz(edge_pieces.text(made.base_table())))

    def test_every_edit_incremental_equals_cold_equals_the_table(self):
        for name in made.EDITS:
            with self.subTest(edit=name):
                folder = self.fresh("edit-" + name)
                table = made.edited(name)
                copy = os.path.join(folder, "incremental.sqlite")
                shutil.copy(self.store, copy)
                incremental, seq = run(copy, self.inputs, table, os.path.join(folder, "incremental.json.gz"))
                cold, _ = run(os.path.join(folder, "cold.sqlite"), self.inputs, table, os.path.join(folder, "cold.json.gz"))
                self.assertEqual(edge_pieces.ungz(incremental), edge_pieces.text(table))
                self.assertEqual(incremental, cold)
                self.assertEqual(journal(copy, seq), differing(made.base_table(), table))
                self.assertTrue(journal(copy, seq))

    def test_an_equal_run_moves_no_seq(self):
        folder = self.fresh("equal")
        copy = os.path.join(folder, "s.sqlite")
        shutil.copy(self.store, copy)
        store = Store(copy)
        before = store.db.execute("SELECT kind, key, seq FROM piece WHERE by='edges' ORDER BY kind, key").fetchall()
        store.close()
        again, seq = run(copy, self.inputs, made.base_table(), os.path.join(folder, "again.json.gz"))
        self.assertEqual(again, self.base_bytes)
        self.assertEqual(journal(copy, seq), set())
        store = Store(copy)
        self.assertEqual(store.db.execute("SELECT kind, key, seq FROM piece WHERE by='edges' ORDER BY kind, key").fetchall(), before)
        edges = Tx(store.db, 0).keys("edge")
        self.assertIn("mm:5:north|", edges)
        self.assertIn("mume:101:east|mume:102:west", edges)
        store.close()

    def untouched(self, copy, out):
        store, base = Store(copy), Store(self.store)
        try:
            seen = Tx(store.db, 0).step("edges")["seen"]
            self.assertEqual(seen, Tx(base.db, 0).step("edges")["seen"])
            self.assertFalse(store.db.execute("SELECT 1 FROM journal WHERE seq>?", (seen,)).fetchall())
        finally:
            store.close()
            base.close()
        self.assertFalse(os.path.exists(out))

    def test_an_id_with_no_room_key_stops_the_step(self):
        folder = self.fresh("nokey")
        copy, out = os.path.join(folder, "s.sqlite"), os.path.join(folder, "out.json.gz")
        shutil.copy(self.store, copy)
        table = made.base_table()
        table["edges"].append(made.edge(9, "east", kind="closed"))
        with self.assertRaises(edge_pieces.NoRoomKey):
            run(copy, self.inputs, made.recount(table), out)
        self.untouched(copy, out)

    def test_an_emit_the_pieces_do_not_give_back_stops_the_step(self):
        """S3: the export checks itself: join(split(emit)) must be the emit's bytes (here: the same table, other spacing)."""
        folder = self.fresh("notemit")
        copy, out, emit = (os.path.join(folder, n) for n in ("s.sqlite", "out.json.gz", "emit.json.gz"))
        shutil.copy(self.store, copy)
        with open(emit, "wb") as handle:
            handle.write(edge_pieces.gz(json.dumps(made.edited("value")).encode("utf-8")))
        store = Store(copy)
        try:
            with self.assertRaises(transform_edges.NotTheEmit):
                transform.run(transform_edges, store, self.inputs[0], out, self.inputs[1], self.inputs[2], say=QUIET,
                              options={"emit_from": emit})
        finally:
            store.close()
        self.untouched(copy, out)

    def test_a_producer_exit_stops_before_the_store(self):
        for status in (1, 75):
            with self.subTest(exit=status):
                folder = self.fresh("exit%d" % status)
                copy, out = os.path.join(folder, "s.sqlite"), os.path.join(folder, "out.json.gz")
                shutil.copy(self.store, copy)
                with mock.patch.object(transform_edges.subprocess, "call", return_value=status) as call, \
                        mock.patch.object(transform_edges, "emit_path", return_value=os.path.join(folder, "emit.json.gz")):
                    code = transform_edges.main(["--map=" + self.inputs[0], "--out=" + out, "--store=" + copy,
                                                 "--readings=" + self.inputs[1], "--people=P.json"])
                self.assertEqual(code, status)
                cmd = call.call_args[0][0]
                self.assertEqual(cmd[:5], ["tools/godot_slot.sh", "./run.sh", "--headless", "--script", "bake/steps/bake_edges.gd"])
                self.assertIn("--emit=" + os.path.join(folder, "emit.json.gz"), cmd)
                self.assertIn("--people=P.json", cmd)
                self.untouched(copy, out)


class OneWriter(unittest.TestCase):
    """By the syntax tree (Python) and by the call (GDScript, shell): no open()/gzip.open()/GzipFile() for writing of a path naming
    edges.json.gz outside the two writers; no def or call of merge/carry_marks outside coarse_bodies; no EdgeTable.patch(),
    touched_faces() or --rooms to bake_edges.gd anywhere."""
    WRITERS = {os.path.join("bake", "transform_edges.py"), os.path.join("bake", "coarse_bodies.py")}
    OPENERS = ("open", "GzipFile")
    DOOR_PATCH = re.compile(r"door_rebake|DoorRebake|edge_patch|door_patch|lay_patch|lay_refit|refit_header|side_refit|PATCH_PATH")
    ROOMS_MODE = re.compile(r"EdgeTable\.(patch|touched_faces)\(|^\s*static func (patch|touched_faces)\(|bake_edges\.gd\b.*--rooms")

    @staticmethod
    def writes(node):
        mode = node.args[1] if len(node.args) >= 2 else next((k.value for k in node.keywords if k.arg == "mode"), None)
        return isinstance(mode, ast.Constant) and any(c in str(mode.value) for c in "wax")

    def test_no_other_writer_of_the_edges_file(self):
        out = []
        for top in ("bake", "tools"):
            for path in sorted(glob.glob(os.path.join(ROOT, top, "**", "*.py"), recursive=True)):
                rel = os.path.relpath(path, ROOT)
                if rel in self.WRITERS:
                    continue
                for node in ast.walk(ast.parse(open(path, encoding="utf-8").read())):
                    if isinstance(node, ast.FunctionDef) and node.name == "carry_marks":
                        out.append("%s:%d defines %s" % (rel, node.lineno, node.name))
                    if not isinstance(node, ast.Call):
                        continue
                    name = node.func.attr if isinstance(node.func, ast.Attribute) else getattr(node.func, "id", "")
                    if name == "carry_marks":
                        out.append("%s:%d calls %s" % (rel, node.lineno, name))
                    named = ast.unparse(node.args[0]) if node.args else ""
                    if name in self.OPENERS and re.search(r"(?<![A-Za-z_])edges\.json", named) and self.writes(node):
                        out.append("%s:%d opens %s for writing" % (rel, node.lineno, named))
        self.assertEqual(out, [])
        self.assertFalse(os.path.exists(os.path.join(ROOT, "tools", "edges_merge.py")))

    def test_the_rooms_mode_stays_deleted(self):
        out = []
        for top in ("bake", "tools", "src", "tests"):
            for path in sorted(glob.glob(os.path.join(ROOT, top, "**", "*"), recursive=True)):
                if not path.endswith((".gd", ".sh", ".py")) or os.path.samefile(path, __file__):
                    continue
                with open(path, encoding="utf-8", errors="replace") as handle:
                    for n, line in enumerate(handle, 1):
                        if (self.ROOMS_MODE.search(line) and not line.lstrip().startswith("#")) or self.DOOR_PATCH.search(line):
                            out.append("%s:%d %s" % (os.path.relpath(path, ROOT), n, line.strip()[:100]))
        self.assertEqual(out, [])


if __name__ == "__main__":
    unittest.main()
