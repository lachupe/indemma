"""The piece store's one collector of what a run read and wrote (bake/shared/store.py recording(), PERF.91 B4): every read goes through a Tx method
and notes its kind, a forked worker's kinds reach the process that began the recording, and no code outside the store touches the piece table."""
import os
import re
import sys
import tempfile
import unittest
import unittest.mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.shared import store as store_mod  # noqa: E402

RAW = re.compile(r"\b(FROM|INTO|UPDATE|JOIN)\s+piece\b", re.I)
OWNER = "bake/shared/store.py"


def python_files():
    for top in ("bake", "tools"):
        for folder, dirs, files in os.walk(os.path.join(ROOT, top)):
            dirs[:] = [d for d in dirs if d != "__pycache__"]
            for name in sorted(files):
                if name.endswith(".py"):
                    yield os.path.join(folder, name)


class Collector(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        scratch = unittest.mock.patch.dict(os.environ, {"SCRATCH": os.path.join(self.tmp.name, "scratch")})
        scratch.start()
        self.addCleanup(scratch.stop)
        self.store = store_mod.Store(os.path.join(self.tmp.name, "pieces.sqlite"))
        self.addCleanup(self.store.close)
        with self.store.tx() as tx:
            tx.put("room", "1", {"x": 1}, "ingest")
            tx.put("people", "1", {"x": 2}, "people")
            tx.put("fact", "1", {"x": 3}, "facts")

    def test_reads_and_writes_note_their_kinds(self):
        with store_mod.recording() as rec:
            tx = self.store.reader()
            tx.get("room", "1")
            tx.keys("people")
            with self.store.tx() as write:
                write.put("fact", "2", {"x": 4}, "facts")
        self.assertEqual(rec.read, {"room", "people"})
        self.assertEqual(rec.written, {"fact"})

    def test_every_reading_method_notes_its_kind(self):
        tx = self.store.reader()
        calls = {"get": ("room", "1"), "get_bytes": ("room", "1"), "all_bytes": ("room",), "keys": ("room",), "all": ("room",), "rows": ("room",), "moved": ("room", 0, 9)}
        for name, args in calls.items():
            with store_mod.recording() as rec:
                getattr(tx, name)(*args)
            self.assertEqual(rec.read, {"room"}, name)
        with store_mod.recording() as rec:
            tx.changed(["room", "people"], 0)
            tx.hashes(["fact"])
        self.assertEqual(rec.read, {"room", "people", "fact"})
        for name, args in {"kinds": (), "live_kinds": (), "live_counts": ()}.items():
            with store_mod.recording() as rec:
                getattr(tx, name)(*args)
            self.assertEqual(rec.read, {"room", "people", "fact"}, name)
        with store_mod.recording() as rec:
            tx.live_hashes("people")
        self.assertEqual(rec.read, {"people"})

    def test_a_forked_workers_kinds_reach_the_recording(self):
        with store_mod.recording() as rec:
            child = os.fork()
            if child == 0:
                try:
                    store_mod.read_piece(self.store.path, "people", "1")
                finally:
                    os._exit(0)
            os.waitpid(child, 0)
        self.assertEqual(rec.read, {"people"})

    def test_a_no_op_put_moves_no_seq_and_a_change_moves_its_kind_only(self):
        before = self.store.reader().seqs(["room", "people", "fact"])
        with self.store.tx() as tx:
            tx.put("room", "1", {"x": 1}, "ingest")
        self.assertEqual(self.store.reader().seqs(["room", "people", "fact"]), before)
        with self.store.tx() as tx:
            tx.put("people", "1", {"x": 9}, "people")
        after = self.store.reader().seqs(["room", "people", "fact"])
        self.assertEqual((after["room"], after["fact"]), (before["room"], before["fact"]))
        self.assertGreater(after["people"], before["people"])


class OneDoor(unittest.TestCase):
    def test_no_code_outside_the_store_touches_the_piece_table(self):
        found = []
        for path in python_files():
            rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
            if rel == OWNER:
                continue
            with open(path, encoding="utf-8") as handle:
                for number, line in enumerate(handle, 1):
                    if RAW.search(line) and "\"\"\"" not in line and not line.lstrip().startswith("#"):
                        found.append("%s:%d" % (rel, number))
        self.assertEqual(found, [], "a read of the piece table that no recording sees: a Tx method in bake/shared/store.py")


if __name__ == "__main__":
    unittest.main()
