"""meshy.py image3d: --texture-model is sent as texture_model; Meshy API v2 wants one on every textured task, so an unchosen
one is what v1 used for that model (no request leaves the machine)."""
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
                return {"output": {"model_urls": {"glb": "x"}}, "id": "t"}

            argv = ["meshy.py", "image3d", "j", "--image", image, "--model", "meshy-t2.5"] + list(extra)
            with mock.patch.object(sys, "argv", argv), mock.patch.object(meshy, "run", fake_run), \
                    mock.patch.object(meshy, "download"), mock.patch.object(meshy, "outline"), \
                    mock.patch.object(meshy, "library"), mock.patch.object(meshy, "job_dir", lambda j: d):
                meshy.main()
        return bodies[0]

    def test_texture_model_is_sent(self):
        self.assertEqual(self.sent("--texture-model", "meshy-n1")["texture_model"], "meshy-n1")

    def test_default_is_v1s_paint_model(self):
        self.assertEqual(self.sent()["texture_model"], "meshy-7")
        self.assertEqual(self.sent("--model", "meshy-6-lite")["texture_model"], "meshy-6-lite")

    def test_smart_topology_by_model_alone(self):
        body = self.sent()
        self.assertNotIn("model_type", body)
        self.assertNotIn("should_remesh", body)
        self.assertTrue(self.sent("--model", "latest")["should_remesh"])

    def test_n1_refuses_words_and_pbr_before_sending(self):
        for extra in (["--texture-prompt", "oak"], ["--pbr"]):
            with self.assertRaises(SystemExit):
                self.sent("--texture-model", "meshy-n1", *extra)


if __name__ == "__main__":
    unittest.main()
