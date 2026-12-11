"""tools/write_guard.py (skills review 2, 2026-12-01): a tool that writes a model or texture from another never writes
over its input unless the caller says --in-place, so a kept or paid source cannot be lost in place."""
# guards: tools/write_guard.py tools/blender tools/meshy/recolour_glb_texture.py tools/meshy_kit/drop_floaters.py
import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT))

import write_guard  # noqa: E402


def blender():
    from bake.shared import paths
    found = paths.machine("BLENDER_BIN")
    return found if found and os.access(found, os.X_OK) else None


class Guard(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="write-guard-"))
        self.addCleanup(shutil.rmtree, self.tmp, True)
        self.model = self.tmp / "a.glb"
        self.model.write_bytes(b"glTF-source")

    def parser(self):
        p = argparse.ArgumentParser()
        p.add_argument("--input")
        p.add_argument("--output")
        return p

    def test_same_path_is_refused_in_every_spelling(self):
        link = self.tmp / "link.glb"
        link.symlink_to(self.model)
        for target in (str(self.model), str(self.tmp / "." / "a.glb"), str(link)):
            with self.assertRaises(SystemExit) as done:
                write_guard.parse(self.parser(), ["--input", str(self.model), "--output", target])
            self.assertIn("refuses to write over its input", str(done.exception.code))

    def test_a_new_output_or_in_place_goes_on(self):
        args = write_guard.parse(self.parser(), ["--input", str(self.model), "--output", str(self.tmp / "b.glb")])
        self.assertFalse(args.in_place)
        args = write_guard.parse(self.parser(), ["--input", str(self.model), "--output", str(self.model), "--in-place"])
        self.assertTrue(args.in_place)

    def test_pairs_form(self):
        with self.assertRaises(SystemExit):
            write_guard.pairs(["--input", str(self.model), "--output", str(self.model), "--spec", "{}"])
        args = write_guard.pairs(["--input", str(self.model), "--in-place", "--output", str(self.model), "--spec", "{}"])
        self.assertEqual(args["--spec"], "{}")

    def test_every_blender_tool_with_input_and_output_parses_through_the_guard(self):
        """The old way (its own parse_args or dict(zip(argv)), or a check of its own) is forbidden: ratchet 0."""
        offenders = []
        for path in sorted((ROOT / "tools" / "blender").glob("*.py")):
            text = path.read_text()
            if '"--input"' not in text or '"--output"' not in text:
                continue
            if re.search(r"\.parse_args\(|dict\(zip\(argv|refuses to overwrite its input", text) or "write_guard." not in text:
                offenders.append(path.name)
        self.assertEqual(offenders, [])

    def test_recolour_glb_texture_refuses_its_input(self):
        done = subprocess.run([sys.executable, str(ROOT / "tools/meshy/recolour_glb_texture.py"), str(self.model), str(self.model)],
                              capture_output=True, text=True)
        self.assertNotEqual(done.returncode, 0)
        self.assertIn("refuses to write over its input", done.stderr)
        self.assertEqual(self.model.read_bytes(), b"glTF-source")

    def test_drop_floaters_writes_in_place_only_when_told(self):
        done = subprocess.run([sys.executable, str(ROOT / "tools/meshy_kit/drop_floaters.py"), "--write", str(self.model)],
                              capture_output=True, text=True)
        self.assertNotEqual(done.returncode, 0)
        self.assertIn("--in-place", done.stderr)
        self.assertEqual(self.model.read_bytes(), b"glTF-source")

    @unittest.skipUnless(blender(), "no Blender on this machine (BLENDER_BIN)")
    def test_a_blender_tool_refuses_its_input(self):
        done = subprocess.run([blender(), "-b", "--factory-startup", "-P", str(ROOT / "tools/blender/cut_above.py"), "--",
                               "--input", str(self.model), "--output", str(self.model), "--above", "0.5"],
                              capture_output=True, text=True, timeout=120)
        self.assertIn("refuses to write over its input", done.stdout + done.stderr)
        self.assertEqual(self.model.read_bytes(), b"glTF-source")


if __name__ == "__main__":
    unittest.main()
