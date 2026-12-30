"""The one code rule of the bake (PERF.91 B2, ADR 0314): a kept result is redone only when something it read changed, data (bake/shared/reads.py)
or code (bake/shared/code_ran.py), never its step's import graph. A fixture step with two modules A and B runs through the store as the bake
runs it (bake/shared/dirty.py); the manifest's code keys are NEEDS BAKE's alone."""
from __future__ import annotations

import ast
import importlib
import os
import shutil
import sys
import tempfile
import unittest
import unittest.mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.shared import code_ran, store as store_mod  # noqa: E402
from tests import scratch_tree  # noqa: E402
from bake.shared.dirty import Dirty  # noqa: E402
from tests.step_codes import codes  # noqa: E402

FORBIDDEN = ("code_key", "code_files", "code_and_kernels", "step_code")
OWNERS = ("bake/needs.py", "bake/shared/manifest.py")


def python_files():
    for top in ("bake", "tools"):
        for folder, dirs, files in os.walk(os.path.join(ROOT, top)):
            dirs[:] = [d for d in dirs if d != "__pycache__"]
            for name in sorted(files):
                if name.endswith(".py"):
                    yield os.path.join(folder, name)


def callers(path):
    with open(path, encoding="utf-8") as handle:
        tree = ast.parse(handle.read(), path)
    imported = {a.asname or a.name for node in ast.walk(tree) if isinstance(node, ast.ImportFrom) and (node.module or "").endswith("manifest")
                for a in node.names if a.name in FORBIDDEN}
    found = []
    for node in ast.walk(tree):
        if isinstance(node, ast.Call):
            fn = node.func
            if isinstance(fn, ast.Attribute) and fn.attr in FORBIDDEN and isinstance(fn.value, ast.Name) and fn.value.id == "manifest":
                found.append((node.lineno, fn.attr))
            elif isinstance(fn, ast.Name) and fn.id in imported:
                found.append((node.lineno, fn.id))
    return found


class OneRule(unittest.TestCase):
    def test_the_manifests_code_keys_are_called_by_needs_and_the_manifest_alone(self):
        rule = []
        for path in python_files():
            rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
            if rel in OWNERS:
                continue
            rule += ["%s:%d %s()" % (rel, line, name) for line, name in callers(path)]
        self.assertEqual(rule, [], "a result keyed by an import graph decides the code fact a second way: take code_ran's record")


class StepStore:
    """A step with two modules: A (its pieces' code) imports B, whose function the step never calls."""

    def setUp(self):
        self.folder = scratch_tree.folder("fixture_code_")
        self.name = os.path.basename(self.folder)
        self.write("__init__.py", "")
        self.write("b.py", "def other():\n    return 1\n")
        self.write("a.py", "from %s import b\n\n\ndef make(key):\n    return key * 2\n" % self.name)
        self.store = store_mod.Store(os.path.join(self.folder, "pieces.sqlite"))
        self.patch = codes({"fixture": "", "outer": ""})
        self.patch.start()
        importlib.invalidate_caches()
        self.a = importlib.import_module(self.name + ".a")

    def tearDown(self):
        self.doCleanups()
        self.assertIsNone(code_ran.current(), "a test left a record running")
        self.patch.stop()
        self.store.close()
        for name in [n for n in sys.modules if n.startswith(self.name)]:
            del sys.modules[name]
        shutil.rmtree(self.folder)

    def write(self, name, text):
        with open(os.path.join(self.folder, name), "w") as handle:
            handle.write(text)

    def run_step(self):
        d = Dirty("fixture", [], store=self.store)
        redone = bool(d.all)
        kept = d.kept_bytes("fixture.piece")
        for key in ("a", "b", "c"):
            if key not in kept:
                d.put("fixture.piece", key, self.a.make(key).encode())
        d.done()
        d.close()
        return redone


class FixtureStep(StepStore, unittest.TestCase):
    def test_an_edit_of_b_reads_the_pieces_back_and_an_edit_of_a_redoes_them(self):
        self.assertTrue(self.run_step())
        self.assertFalse(self.run_step())
        self.write("b.py", "def other():\n    return 22\n")
        self.assertFalse(self.run_step(), "B was imported, its function never ran: its pieces read back")
        self.write("a.py", "from %s import b\n\n\ndef make(key):\n    return key + key + key\n" % self.name)
        importlib.reload(self.a)
        self.assertTrue(self.run_step(), "A ran: its pieces are redone")
        self.assertFalse(self.run_step())

    def test_an_inner_steps_files_stay_out_of_the_outer_steps_set_in_the_store(self):
        outer = Dirty("outer", [], store=self.store)
        self.run_step()
        outer.put("outer.piece", "x", b"x")
        outer.done()
        outer.close()
        row = self.store.db.execute("SELECT code FROM step WHERE name='outer'").fetchone()
        held = code_ran.load(store_mod.Tx(self.store.db, 0), "outer", row[0].partition("|")[0])
        inner = self.store.db.execute("SELECT code FROM step WHERE name='fixture'").fetchone()
        inner_held = code_ran.load(store_mod.Tx(self.store.db, 0), "fixture", inner[0].partition("|")[0])
        self.assertTrue(any(name.endswith("/a.py") for name in inner_held))
        self.assertTrue(held)
        self.assertFalse(any(name.endswith("/a.py") for name in held))

    def test_a_step_that_does_not_report_itself_says_its_code_line_when_done(self):
        said = []
        with unittest.mock.patch("bake.shared.common.log", side_effect=said.append):
            self.run_step()
            self.run_step()
        self.assertEqual(len(said), 2)
        self.assertIn("fixture code: ", said[0])
        self.assertIn("0 redone for code", said[1])

    def test_a_comment_edit_of_a_keeps_the_pieces(self):
        self.run_step()
        self.write("a.py", "from %s import b\n\n\ndef make(key):\n    # a note\n    return key * 2\n" % self.name)
        self.assertFalse(self.run_step())

    def test_a_piece_without_a_set_is_redone_once(self):
        self.run_step()
        self.store.db.execute("UPDATE step SET code='' WHERE name='fixture'")
        self.store.db.commit()
        self.assertTrue(self.run_step())
        self.assertFalse(self.run_step())

    def test_a_run_that_redid_some_pieces_keeps_the_code_of_the_pieces_it_read_back(self):
        self.run_step()
        self.store.db.execute("DELETE FROM piece WHERE kind='fixture.piece' AND key='a'")
        self.store.db.commit()
        self.assertFalse(self.run_step())
        self.write("a.py", "from %s import b\n\n\ndef make(key):\n    return key * 4\n" % self.name)
        self.assertTrue(self.run_step())


class PatchCode(StepStore, unittest.TestCase):
    """A kept patch (bake/planes/join_pieces.py) is laid again only under the code and the tables that made it."""

    def solve(self, step):
        from bake.planes import join_pieces
        from bake.shared.piece_digest import DIGEST
        pieces = join_pieces.Patches(step, "solve", store=self.store)
        got = pieces.get("all", b"d" * DIGEST)
        if got is None:
            got = self.a.make("k")
            pieces.put("all", b"d" * DIGEST, got)
        pieces.done()
        return got

    def test_a_solver_edit_solves_again(self):
        with codes({"land.solve": ""}):
            self.assertEqual((self.solve("land"), self.solve("land")), ("kk", "kk"))
            self.write("a.py", "from %s import b\n\n\ndef make(key):\n    return key + key + key\n" % self.name)
            importlib.reload(self.a)
            self.assertEqual(self.solve("land"), "kkk")

    def table_reader(self):
        self.write("table.json", '"original"')
        self.write("a.py", "import json\nimport os\ndef make(key):\n"
                   "    with open(os.path.join(os.path.dirname(__file__), 'table.json')) as handle:\n"
                   "        return json.load(handle)\n")
        importlib.reload(self.a)

    def test_a_recorded_table_change_solves_again(self):
        self.table_reader()
        with codes({"land.solve": ""}):
            self.assertEqual(self.solve("land"), "original")
            self.write("table.json", '"changed"')
            self.assertEqual(self.solve("land"), "changed")

    def test_a_declared_table_change_solves_again(self):
        from bake.planes import join_pieces
        from bake.shared import manifest
        from bake.shared.piece_digest import DIGEST
        table = {"data/table.json": "old"}
        with codes({"land.solve": ""}), unittest.mock.patch.object(manifest, "step_data", side_effect=lambda _step: table):
            self.solve("land")
            table["data/table.json"] = "new"
            pieces = join_pieces.Patches("land", "solve", store=self.store)
            self.addCleanup(pieces.d.close)
            self.assertIsNone(pieces.find("all", b"d" * DIGEST))


class CacheHit(unittest.TestCase):
    def test_an_entry_without_a_set_or_with_a_changed_file_is_not_a_hit(self):
        folder = scratch_tree.folder("cache_hit_")
        self.addCleanup(shutil.rmtree, folder, True)
        path = os.path.join(folder, "m.py")
        with open(path, "w") as handle:
            handle.write("x = 1\n\n\ndef f():\n    return x\n")
        recorded = code_ran.sums([path])
        self.assertTrue(code_ran.hit(recorded))
        self.assertFalse(code_ran.hit(None))
        self.assertFalse(code_ran.hit({}))
        with open(path, "w") as handle:
            handle.write("x = 12\n\n\ndef f():\n    return x\n")
        self.assertFalse(code_ran.hit(recorded))
        self.assertEqual(code_ran.changed_files(recorded), [os.path.relpath(path, ROOT).replace(os.sep, "/")])

    def test_a_hit_hands_its_files_to_the_record_running(self):
        folder = scratch_tree.folder("cache_hit_")
        self.addCleanup(shutil.rmtree, folder, True)
        path = os.path.join(folder, "m.py")
        with open(path, "w") as handle:
            handle.write("def f():\n    return 1\n")
        recorded = code_ran.sums([path])
        with code_ran.step("hit") as record:
            self.assertTrue(code_ran.hit(recorded))
        self.assertIn(os.path.realpath(path), record.files)

    def recorded_module(self):
        folder = scratch_tree.folder("cache_hit_")
        self.addCleanup(shutil.rmtree, folder, True)
        path = os.path.join(folder, "m.py")
        with open(path, "w") as handle:
            handle.write("def f():\n    return 1\n")
        return path, code_ran.sums([path])

    def test_a_set_is_compared_once_a_record_and_its_files_join_at_every_hit(self):
        path, recorded = self.recorded_module()
        with unittest.mock.patch.object(code_ran, "unchanged", side_effect=code_ran.unchanged) as compared:
            with code_ran.step("outer") as outer:
                for _ in range(3):
                    self.assertTrue(code_ran.hit(dict(recorded)))
                self.assertEqual(compared.call_count, 1)
                outer.files.clear()
                self.assertTrue(code_ran.hit(dict(recorded)))
                self.assertIn(os.path.realpath(path), outer.files)
                with code_ran.step("inner") as inner:
                    self.assertTrue(code_ran.hit(dict(recorded)))
                self.assertIn(os.path.realpath(path), inner.files)
            self.assertEqual(compared.call_count, 2)
            for _ in range(2):
                self.assertTrue(code_ran.hit(dict(recorded)))
            self.assertEqual(compared.call_count, 4)

    def test_an_answer_ends_with_its_record_and_a_file_changed_under_it_is_held_as_changed(self):
        path, recorded = self.recorded_module()
        with code_ran.step("first") as first:
            self.assertTrue(code_ran.hit(recorded))
            with open(path, "w") as handle:
                handle.write("def f():\n    return 1000\n")
            self.assertTrue(code_ran.hit(recorded))
            with code_ran.step("inner"):
                self.assertFalse(code_ran.hit(recorded))
        name, = recorded
        self.assertEqual(first.code()[name], code_ran.CHANGED)
        self.assertFalse(code_ran.hit(recorded))
        with code_ran.step("second"):
            self.assertFalse(code_ran.hit(recorded))
            self.assertFalse(code_ran.hit(recorded))


if __name__ == "__main__":
    unittest.main()
