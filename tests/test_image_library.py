"""The picture library's committed record is the union of every machine's store (the user's desktop, 2026-10-08).

tools/images/img.py wrote data/images/library.json from the store of the machine it ran on alone, on every `new`,
`edit`, `note`, `import`, `move` and `index`. Each machine has its own store (outside git), so the first picture made
on the desktop turned the laptop's 71 records into 1. Now a record whose picture is not in this machine's store is
kept as it is; a record of this store is written from its sidecar; a rename made here drops the old id.
"""
import contextlib
import importlib.util
import io
import json
import os
import tempfile
import unittest
from unittest import mock

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")


def load(name):
    spec = importlib.util.spec_from_file_location(name, os.path.join(ROOT, "tools/images/img.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


class Library(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        self.store = os.path.join(self.dir.name, "storage", "images")
        self.index = os.path.join(self.dir.name, "library.json")
        os.makedirs(self.store)
        patch = mock.patch.dict(os.environ, {"IMAGES_STORE": self.store, "IMAGES_INDEX": self.index})
        patch.start()
        self.addCleanup(patch.stop)
        self.img = load("image_library_probe")

    def here(self, name, **fields):
        """A picture of this machine's store: its record beside a (tiny, not a real) picture file."""
        record = dict({"id": name, "file": os.path.basename(name) + ".png"}, **fields)
        self.img.save(record)
        with open(os.path.join(self.store, os.path.dirname(name), record["file"]), "wb") as out:
            out.write(b"not a picture")
        return record

    def listed(self):
        with open(self.index, encoding="utf-8") as source:
            return json.load(source)

    def write_index(self, records):
        with open(self.index, "w", encoding="utf-8") as out:
            json.dump({"store": "storage/images", "count": len(records), "images": records}, out)

    def run_index(self, **more):
        # The catalogue page needs real pictures for its thumbnails; the record is what is under test.
        with mock.patch.dict("sys.modules", {"PIL": None}), contextlib.redirect_stdout(io.StringIO()) as said:
            self.img.index(**more)
        return said.getvalue()

    def test_another_machines_records_are_kept(self):
        laptop = [{"id": "elven/walls/wall-panel", "file": "wall-panel.png", "prompt": "a wall", "used_by": [{"job": "elven-wall"}]},
                  {"id": "men/rangers/ranger-north", "file": "ranger-north.png", "verdict": "kept"}]
        self.write_index(laptop)
        self.here("angmar/buildings/dark-tower", prompt="a tower")
        said = self.run_index()
        data = self.listed()
        self.assertEqual([r["id"] for r in data["images"]],
                         ["angmar/buildings/dark-tower", "elven/walls/wall-panel", "men/rangers/ranger-north"])
        self.assertEqual(data["count"], 3)
        self.assertEqual([r for r in data["images"] if r["id"] != "angmar/buildings/dark-tower"], laptop,
                         "a record of another store is kept exactly as it was")
        self.assertIn("1 in this store, 2 kept", said)

    def test_writing_twice_changes_nothing(self):
        self.write_index([{"id": "a/b/elsewhere", "file": "elsewhere.png"}])
        self.here("a/b/here")
        self.run_index()
        first = open(self.index, encoding="utf-8").read()
        self.run_index()
        self.assertEqual(open(self.index, encoding="utf-8").read(), first)

    def test_this_stores_record_wins_over_the_index(self):
        self.write_index([{"id": "a/b/here", "file": "here.png", "verdict": "old"}])
        self.here("a/b/here", verdict="new")
        self.run_index()
        self.assertEqual([(r["id"], r["verdict"]) for r in self.listed()["images"]], [("a/b/here", "new")])

    def test_a_rename_here_drops_the_old_id_and_the_links_follow(self):
        self.write_index([{"id": "a/b/old", "file": "old.png"},
                          {"id": "a/b/child-elsewhere", "file": "c.png", "from": ["a/b/old", "a/b/other"]}])
        self.here("a/b/new")
        self.run_index(moved={"a/b/old": "a/b/new"})
        images = {r["id"]: r for r in self.listed()["images"]}
        self.assertEqual(sorted(images), ["a/b/child-elsewhere", "a/b/new"])
        self.assertEqual(images["a/b/child-elsewhere"]["from"], ["a/b/new", "a/b/other"])

    def test_no_index_yet(self):
        self.here("a/b/here")
        self.run_index()
        self.assertEqual(self.listed()["count"], 1)

    def test_a_broken_index_is_not_written_over(self):
        with open(self.index, "w", encoding="utf-8") as out:
            out.write('{"images": [{"id": "a/b/laptop"')
        self.here("a/b/here")
        with self.assertRaises(SystemExit), contextlib.redirect_stderr(io.StringIO()):
            self.run_index()
        self.assertEqual(open(self.index, encoding="utf-8").read(), '{"images": [{"id": "a/b/laptop"')

    def test_the_committed_library_still_has_the_laptops_pictures(self):
        """The 71 records of the laptop's store, dropped once on 2026-10-08 and put back by hand."""
        with open(os.path.join(ROOT, "data/images/library.json"), encoding="utf-8") as source:
            data = json.load(source)
        self.assertEqual(data["count"], len(data["images"]))
        self.assertGreaterEqual(data["count"], 73)
        ids = {r["id"] for r in data["images"]}
        for name in ("things/props/headstone", "things/shields/bejewelled-shield"):
            self.assertIn(name, ids)


if __name__ == "__main__":
    unittest.main()
