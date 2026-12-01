"""Pictures in bulk from the ChatGPT desktop app (the user, 2026-10-10: "Adjust pipeline to tell me to generate images
based on bulk description files"): export writes numbered blocks of the things that want a picture, import files the
saved pictures back into the library and the things, by name or by order, and checks them.
"""
import contextlib
import importlib.util
import io
import json
import os
import sys
import tempfile
import time
import unittest
from unittest import mock

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, os.path.join(ROOT, "tools", "images"))


def load(name, path):
    spec = importlib.util.spec_from_file_location(name, os.path.join(ROOT, path))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def thing(tid, route="meshy", brief="a tall grey watchman in a hooded cloak, plain background", pictures=None):
    family = tid.split(":")[0]
    return {"id": tid, "family": family, "aliases": [], "subject": {"db": "hand"}, "decision": None,
            "briefs": [{"brief": brief, "route": route, "culture": "bree-land", "category": "", "v": "t"}],
            "prompts": [], "pictures": pictures or [], "jobs": [], "models": [], "active": {"brief": 0},
            "status": "briefed"}


class Bulk(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        self.store = os.path.join(self.dir.name, "storage", "images")
        os.makedirs(self.store)
        self.things = os.path.join(self.dir.name, "things")
        patch = mock.patch.dict(os.environ, {"IMAGES_STORE": self.store,
                                             "IMAGES_INDEX": os.path.join(self.dir.name, "library.json")})
        patch.start()
        self.addCleanup(patch.stop)
        sys.modules.pop("img", None)
        self.bulk = load("bulk_probe", "tools/images/bulk_images.py")
        self.core = self.bulk.core
        things = mock.patch.object(self.core, "THINGS", self.things)
        things.start()
        self.addCleanup(things.stop)
        for record in [thing("mob:watchman"), thing("mob:pack-man", route="pack"), thing("mob:pictured", pictures=[{"id": "x/y/z"}]),
                       thing("item:grey-cloak", route=None, brief="a long grey wool cloak laid flat, plain background")]:
            self.core.save(record)

    def quiet(self, *argv):
        out = io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(io.StringIO()):
            self.bulk.main(list(argv))
        return out.getvalue()

    def picture(self, path, size=(1024, 1536), alpha=True):
        from PIL import Image
        Image.new("RGBA" if alpha else "RGB", size, (90, 90, 90, 0) if alpha else (90, 90, 90)).save(path)
        return path

    def test_export_picks_the_things_that_want_a_picture(self):
        said = self.quiet("export", "--name", "b1")
        folder = os.path.join(self.store, "bulk", "b1")
        batch = json.load(open(os.path.join(folder, "batch.json")))
        self.assertEqual([b["thing"] for b in batch["blocks"]], ["mob:watchman", "item:grey-cloak"])
        self.assertIn("ChatGPT desktop app", said)
        self.assertIn("import b1", said)
        text = open(os.path.join(folder, "prompts.md")).read()
        self.assertIn("## 1. 001-watchman.png", text)
        self.assertIn("Save as: 002-grey-cloak.png", text)
        self.assertIn("a tall grey watchman", text)
        self.assertTrue(os.path.isdir(os.path.join(folder, "inbox")))
        # A thing a batch still waits for is not exported again.
        self.assertIn("no thing waits", self.quiet("export", "--name", "b2"))

    def test_import_by_name_files_the_picture_and_the_thing(self):
        self.quiet("export", "--name", "b1", "--family", "mob")
        inbox = os.path.join(self.store, "bulk", "b1", "inbox")
        self.picture(os.path.join(inbox, "001-watchman.png"))
        said = self.quiet("import", "b1")
        self.assertIn("1 filed now, 0 still open", said)
        record = self.core.load("mob:watchman")
        self.assertEqual(record["pictures"][0]["id"], "things/mob/watchman")
        self.assertEqual(self.core.derived_status(record), "pictured")
        self.assertTrue(os.path.exists(os.path.join(self.store, "things", "mob", "watchman.png")))
        self.assertTrue(os.path.exists(os.path.join(self.store, "bulk", "b1", "done", "001-watchman.png")))
        self.assertFalse(os.listdir(inbox))

    def test_import_by_order_and_the_checks(self):
        self.quiet("export", "--name", "b1")
        downloads = os.path.join(self.dir.name, "Downloads")
        os.makedirs(downloads)
        first = self.picture(os.path.join(downloads, "ChatGPT Image 1.png"))
        second = self.picture(os.path.join(downloads, "ChatGPT Image 2.png"), size=(300, 300), alpha=False)
        os.utime(first, (time.time() - 60, time.time() - 60))
        said = self.quiet("import", "b1", "--from", downloads, "--by", "order")
        self.assertIn("1 mob:watchman <- ChatGPT Image 1.png", said)
        self.assertIn("refused 2", said)
        self.assertIn("1 filed now, 1 still open", said)
        self.assertTrue(os.path.exists(second), "a refused picture is left where it was")

    def test_a_picture_of_another_shape_is_told_not_refused(self):
        self.quiet("export", "--name", "b1", "--family", "item")
        inbox = os.path.join(self.store, "bulk", "b1", "inbox")
        self.picture(os.path.join(inbox, "1.png"), size=(1024, 1536), alpha=False)
        said = self.quiet("import", "b1")
        self.assertIn("where 1024x1024 was asked", said)
        self.assertIn("1 filed now", said)


if __name__ == "__main__":
    unittest.main()
