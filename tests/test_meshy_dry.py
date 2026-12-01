"""meshy.py --dry (skills review 1, 2026-12-01): every step that costs credits takes --dry, which prints the request and
sends nothing; the guard before paid spend that skill indemma-create-models names must exist and hold."""
# guards: tools/meshy/meshy.py
from pathlib import Path
import contextlib
import io
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools" / "meshy"))
sys.path.insert(0, str(ROOT / "tools"))

import meshy  # noqa: E402

FREE = {"balance", "outline"}   # the steps that cost nothing; every other one must take --dry


def steps():
    action = next(a for a in meshy.parser()._actions if a.dest == "command")
    return action.choices


class Dry(unittest.TestCase):
    def test_every_paid_step_takes_dry(self):
        for name, sub in steps().items():
            if name not in FREE:
                self.assertIn("--dry", sub._option_string_actions, name)

    def test_a_dry_run_sends_nothing(self):
        with tempfile.TemporaryDirectory() as d:
            png = os.path.join(d, "a.png")
            glb = os.path.join(d, "a.glb")
            body = os.path.join(d, "body.json")
            open(png, "wb").write(b"\x89PNG")
            open(glb, "wb").write(b"glTF")
            json.dump({"mode": "preview", "prompt": "a crate"}, open(body, "w"))
            job = os.path.join(d, "job")
            os.makedirs(job)
            open(os.path.join(job, "image.png"), "wb").write(b"\x89PNG")
            for step in ("text3d", "image3d"):
                with open(os.path.join(job, "tasks.jsonl"), "a") as out:
                    out.write(json.dumps({"step": step, "id": "t-" + step, "status": "SUCCEEDED"}) + "\n")
            given = {"image": ["--prompt", "a crate"], "image3d": ["--image", png], "multi3d": [], "text3d": ["--body", body],
                     "refine": [], "retexture": ["--from-image"], "remesh": ["--model", glb], "rig": ["--model", glb]}
            self.assertEqual(set(given), set(steps()) - FREE, "a new paid step needs a dry case here")

            def no_network(*a, **k):
                raise AssertionError("a dry run reached the network")

            for step, extra in given.items():
                out = io.StringIO()
                with mock.patch.object(sys, "argv", ["meshy.py", step, "job", *extra, "--dry"]), \
                        mock.patch.object(meshy, "STORE", d), mock.patch.object(meshy, "call", no_network), \
                        mock.patch.object(meshy, "key", no_network), mock.patch("urllib.request.urlopen", no_network), \
                        mock.patch("urllib.request.urlretrieve", no_network), contextlib.redirect_stdout(out):
                    with self.assertRaises(SystemExit) as done:
                        meshy.main()
                self.assertIn(done.exception.code, (0, None), step)
                self.assertTrue(json.loads(out.getvalue())["dry"], step)
                meshy.DRY = False


if __name__ == "__main__":
    unittest.main()
