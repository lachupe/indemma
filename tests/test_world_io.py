"""BAKE.3 step 1: one reader of a baked world folder (bake/shared/world_io.py). The runs' mask and labels are the loops every reader
had; the folder's files are decoded as the bake wrote them; no tool keeps its own decoder of water.bin or height.bin."""
import json
import os
import re
import subprocess
import sys
import tempfile
import unittest
import zlib

import numpy as np

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, ROOT)

from bake.shared import world_io  # noqa: E402
from bake.shared.fineio import write_fine  # noqa: E402


def looped(runs, shape, code=None):
    """The readers' old loop (bake/planes/face_kinds.py load_water(), bake/tools/landmarks.py water_labels())."""
    labels, wet = np.zeros(shape, np.int32), np.zeros(shape, bool)
    for row, first, length, reach in runs.tolist():
        if not 0 <= row < shape[0]:
            continue
        if code is not None:
            if not 0 <= reach < len(code):
                continue
            reach = code[reach]
        labels[row, first:first + length] = reach
        wet[row, first:first + length] = True
    return labels, wet


class Runs(unittest.TestCase):
    def test_mask_and_labels_are_the_loops(self):
        rng = np.random.default_rng(7)
        shape = (40, 56)
        runs = np.stack([rng.integers(-2, 43, 300), rng.integers(0, 56, 300), rng.integers(0, 20, 300), rng.integers(1, 30, 300)], 1)
        runs = runs.astype("<i4")
        labels, wet = looped(runs, shape)
        self.assertTrue(np.array_equal(world_io.runs_labels(runs, shape), labels))
        self.assertTrue(np.array_equal(world_io.runs_mask(runs, shape), wet))
        code = np.arange(20, dtype=np.uint8) * 3
        self.assertTrue(np.array_equal(world_io.runs_labels(runs, shape, np.uint8, code), looped(runs, shape, code)[0].astype(np.uint8)))
        self.assertFalse(world_io.runs_mask(np.zeros((0, 4), "<i4"), shape).any())


class Folder(unittest.TestCase):
    def test_a_folder_reads_back_what_was_written(self):
        with tempfile.TemporaryDirectory() as folder:
            fine = (np.arange(16 * 24, dtype=np.float32).reshape(16, 24) % 50).astype(np.float16)
            codec, sha, size = write_fine(os.path.join(folder, "height_fine.bin"), fine, 3)
            coarse = fine[::4, ::4].copy()
            with open(os.path.join(folder, "height.bin"), "wb") as handle:
                handle.write(zlib.compress(coarse.astype("<f2").tobytes(), 9))
            cuts = np.arange(4 * 6, dtype=np.uint8).reshape(4, 6)
            with open(os.path.join(folder, "cuts.bin"), "wb") as handle:
                handle.write(zlib.compress(cuts.tobytes(), 9))
            runs = np.array([[1, 2, 3, 5], [4, 20, 9, 6]], "<i4")
            with open(os.path.join(folder, "water.bin"), "wb") as handle:
                handle.write(zlib.compress(runs.tobytes(), 9))
            meta = {"box": {"west": 0, "east": 2, "south": 0, "north": 1},
                    "height": {"file": "height.bin", "width": 6, "height": 4},
                    "height_fine": {"file": "height_fine.bin", "width": 24, "height": 16, "codec": codec, "sha256": sha, "bytes": size},
                    "surface": {"cuts": {"file": "cuts.bin", "width": 6, "height": 4}}}
            with open(os.path.join(folder, "world.json"), "w") as handle:
                json.dump(meta, handle)
            world = world_io.WorldFolder(folder)
            self.assertTrue(np.array_equal(world.fine, fine))
            self.assertTrue(np.array_equal(world.coarse, coarse))
            self.assertTrue(np.array_equal(world.raster("cuts"), cuts))
            self.assertTrue(np.array_equal(world.runs, runs))
            self.assertEqual(int(world.wet.sum()), 3 + 4)          # the second run is cut at the east edge
            self.assertEqual(int(world.labels[4, 23]), 6)
            self.assertIs(world.fine, world.fine)                   # decoded once
            os.remove(os.path.join(folder, "water.bin"))
            self.assertIsNone(world_io.WorldFolder(folder).wet)


class Held(unittest.TestCase):
    """BAKE.3 step 2: the planes stage's passes write the world through one held folder: a pass reads what the one before wrote, the
    disk is untouched until flush(), and flush() opens each file for writing once."""

    def folder(self, root):
        fine = (np.arange(16 * 24, dtype=np.float32).reshape(16, 24) % 50).astype(np.float16)
        codec, sha, size = write_fine(os.path.join(root, "height_fine.bin"), fine, 3)
        meta = {"box": {"west": 0, "east": 2, "south": 0, "north": 1},
                "height": {"file": "height.bin", "width": 12, "height": 8, "texels_per_room": 4, "min": 0, "max": 0},
                "height_fine": {"file": "height_fine.bin", "width": 24, "height": 16, "codec": "zstd", "sha256": sha, "bytes": size,
                                "min": 0, "max": 0}}
        with open(os.path.join(root, "world.json"), "w") as handle:
            json.dump(meta, handle)
        with open(os.path.join(root, "heights.json"), "w") as handle:
            json.dump({"rooms": {"1": {"floor": 1.0}}}, handle)
        return fine

    def test_held_writes_read_back_and_flush_once(self):
        import hashlib
        with tempfile.TemporaryDirectory() as root:
            fine = self.folder(root)
            before = {n: open(os.path.join(root, n), "rb").read() for n in os.listdir(root)}
            opened = []

            def hook(event, args):
                if event == "open" and isinstance(args[0], str) and args[0].startswith(root) and args[1] and any(c in str(args[1]) for c in "wax+"):
                    opened.append(os.path.basename(args[0]))
            sys.addaudithook(hook)
            world = world_io.WorldFolder(root, held=True)
            for step in range(3):                       # three passes, each reading the last one's land and floors
                meta, heights = world.load("world.json"), world.load("heights.json")
                land = np.array(world.fine, np.float32) + 1.0
                heights["rooms"]["1"]["floor"] += 1.0
                world.put_fine(land, meta)
                world.dump("heights.json", heights)
                world.dump("world.json", meta, indent="\t")
            self.assertEqual(opened, [])
            self.assertEqual({n: open(os.path.join(root, n), "rb").read() for n in os.listdir(root)}, before)
            self.assertEqual(world.load("heights.json")["rooms"]["1"]["floor"], 4.0)
            self.assertTrue(np.array_equal(world.fine, (fine.astype(np.float32) + 3.0).astype(np.float16)))
            written = world.flush()
            self.assertEqual(sorted(opened), sorted(written))
            self.assertEqual(sorted(written), ["height.bin", "height_fine.bin", "heights.json", "world.json"])
            disk = world_io.WorldFolder(root)
            data = open(os.path.join(root, "height_fine.bin"), "rb").read()
            self.assertEqual(disk.meta["height_fine"]["sha256"], hashlib.sha256(data).hexdigest())   # world.json names the file as stored
            self.assertEqual(disk.meta["height_fine"]["bytes"], len(data))
            self.assertTrue(np.array_equal(disk.coarse, disk.fine.reshape(8, 2, 12, 2).astype(np.float32).mean((1, 3)).astype(np.float16)))

    def test_the_stage_writes_no_world_file_but_through_the_folder(self):
        """planes_faces_stage's passes after the tiles, massifs.apply(), word_cliffs.apply() and face_kinds.run() write through the
        folder: no open(..., "w") of a world file and no hand zstd/zlib writer of the grid in them."""
        import ast
        for rel, names in (("bake/planes/planes_faces_stage.py", ("join_tiles", "contract")), ("bake/planes/massifs.py", ("apply",)),
                           ("bake/planes/word_cliffs.py", ("apply",)), ("bake/planes/face_kinds.py", ("run",))):
            with open(os.path.join(ROOT, rel)) as handle:
                tree = ast.parse(handle.read())
            for node in ast.walk(tree):
                if isinstance(node, ast.FunctionDef) and node.name in names:
                    text = ast.unparse(node)
                    self.assertNotRegex(text, r"open\([^)]*['\"][wa]b?['\"]", "%s %s" % (rel, node.name))
                    self.assertNotIn("zstd.compress", text, "%s %s" % (rel, node.name))


class OneDecoder(unittest.TestCase):
    """No tool but the two modules decodes water.bin's runs or height.bin by hand (the writers are BAKE.3 step 2's)."""

    def test_no_hand_decoder_left(self):
        files = subprocess.run(["git", "ls-files", "tools/*.py", "tools/**/*.py", "bake/*.py"], cwd=ROOT, capture_output=True, text=True).stdout.split()
        pattern = re.compile(r"frombuffer\(\s*zlib\.decompress|frombuffer\(\s*_inflate|frombuffer\(\s*read_deflated")
        study = ("tools/block_texts_study.py", "tools/one_place/")
        bad = []
        for rel in files:
            if rel in ("bake/shared/world_io.py", "bake/shared/fineio.py") or rel.startswith(study):
                continue
            with open(os.path.join(ROOT, rel)) as handle:
                for number, line in enumerate(handle, 1):
                    if pattern.search(line):
                        bad.append("%s:%d" % (rel, number))
        self.assertEqual(bad, [])


class StepPair(unittest.TestCase):
    def test_a_step_reads_its_in_and_writes_its_out_alone(self):
        with tempfile.TemporaryDirectory() as root:
            given, out = os.path.join(root, "in"), os.path.join(root, "out")
            os.makedirs(given)
            os.makedirs(out)
            with open(os.path.join(given, "world.json"), "w") as handle:
                json.dump({"a": 1}, handle)
            for held in (False, True):
                folder = world_io.WorldFolder(given, held=held, out=out)
                meta = folder.load("world.json")
                meta["b"] = 2
                folder.dump("world.json", meta)
                self.assertEqual(folder.load("world.json"), {"a": 1, "b": 2})
                folder.flush()
                self.assertEqual(world_io.WorldFolder(given).load("world.json"), {"a": 1})
                self.assertEqual(world_io.WorldFolder(out).load("world.json"), {"a": 1, "b": 2})
                os.remove(os.path.join(out, "world.json"))


if __name__ == "__main__":
    unittest.main()
