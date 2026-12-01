"""meshy.py image3d: --texture-model is sent as texture_model, and left out when not given (no request leaves the machine)."""
from pathlib import Path
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools" / "meshy"))
sys.path.insert(0, str(ROOT / "tools"))

import meshy  # noqa: E402


class Image3dTextureModel(unittest.TestCase):
    def sent(self, *extra):
        with tempfile.TemporaryDirectory() as d:
            image = os.path.join(d, "a.png")
            open(image, "wb").write(b"\x89PNG")
            bodies = []

            def fake_run(job, step, path, body, shown=None):
                bodies.append(body)
                return {"model_urls": {"glb": "x"}, "id": "t"}

            argv = ["meshy.py", "image3d", "j", "--image", image, "--model", "meshy-t2.5"] + list(extra)
            with mock.patch.object(sys, "argv", argv), mock.patch.object(meshy, "run", fake_run), \
                    mock.patch.object(meshy, "download"), mock.patch.object(meshy, "outline"), \
                    mock.patch.object(meshy, "library"), mock.patch.object(meshy, "job_dir", lambda j: d):
                meshy.main()
        return bodies[0]

    def test_texture_model_is_sent(self):
        self.assertEqual(self.sent("--texture-model", "meshy-n1")["texture_model"], "meshy-n1")

    def test_default_sends_none(self):
        self.assertNotIn("texture_model", self.sent())


if __name__ == "__main__":
    unittest.main()
