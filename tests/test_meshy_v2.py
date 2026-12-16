"""Meshy API v2 (2026-12-02; v1 stops 2027-03-15): meshy.py is the one sender. A task is created by POST on its endpoint,
read back from /tasks/ID, and its results sit under "output"; a field v2 refuses stops before a request leaves the
machine. The replies here are made up in the shape of docs.meshy.ai/en/api/v2/tasks (fetched 2026-12-03)."""
# guards: tools/meshy/meshy.py tools/images/img.py
from pathlib import Path
import contextlib
import io
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools" / "meshy"))
sys.path.insert(0, str(ROOT / "tools" / "images"))
sys.path.insert(0, str(ROOT / "tools"))

import meshy  # noqa: E402


def no_network(*a, **k):
    raise AssertionError("a request left the machine")


class FakeMeshy:
    """Answers meshy.call like API v2: the create reply is the task object, reads go to /tasks/ID."""

    def __init__(self, output, polls=2):
        self.output, self.polls, self.sent = output, polls, []

    def __call__(self, method, path, body=None):
        self.sent.append((method, path, body))
        if method == "POST":
            return {"id": "018a-task", "type": "x", "status": "PENDING", "progress": 0, "output": None}
        assert path == "/tasks/018a-task", path
        self.polls -= 1
        if self.polls > 0:
            return {"id": "018a-task", "status": "IN_PROGRESS", "progress": 40, "output": None}
        return {"id": "018a-task", "status": "SUCCEEDED", "progress": 100, "consumed_credits": 5,
                "task_error": None, "output": self.output}


class Send(unittest.TestCase):
    def test_create_then_read_tasks_route(self):
        fake = FakeMeshy({"model_urls": {"glb": "https://x/m.glb"}})
        with mock.patch.object(meshy, "call", fake), mock.patch.object(meshy.time, "sleep"), \
                contextlib.redirect_stderr(io.StringIO()):
            task = meshy.send("/remesh", {"model_url": "data:,"})
        self.assertEqual([(m, p) for m, p, _ in fake.sent], [("POST", "/remesh"), ("GET", "/tasks/018a-task"),
                                                              ("GET", "/tasks/018a-task")])
        self.assertEqual(meshy.glb_url(task), "https://x/m.glb")
        self.assertEqual(task["id"], "018a-task")

    def test_base_is_v2(self):
        self.assertTrue(meshy.BASE.endswith("/openapi/v2"))

    def test_v1_fields_stop_before_the_network(self):
        for body in ({"mode": "preview", "prompt": "a crate"}, {"model_type": "smart-topology"},
                     {"remove_background": True}, {"image_style_url": "x"}, {"symmetry_mode": "auto"}):
            with mock.patch("urllib.request.urlopen", no_network), mock.patch.object(meshy, "key", lambda: "msy_x"):
                with self.assertRaises(SystemExit) as stop:
                    meshy.call("POST", "/text-to-3d", body)
            self.assertIn("API v2 refuses", str(stop.exception))


class Steps(unittest.TestCase):
    def run_step(self, argv, output, prepare=None):
        with tempfile.TemporaryDirectory() as d:
            glb = os.path.join(d, "a.glb")
            png = os.path.join(d, "a.png")
            open(glb, "wb").write(b"glTF")
            open(png, "wb").write(b"\x89PNG")
            fake = FakeMeshy(output, polls=1)
            got = []
            pictures = mock.MagicMock()
            pictures.return_value.picture.return_value = png
            with mock.patch.object(sys, "argv", ["meshy.py"] + [a.format(glb=glb, png=png) for a in argv]), \
                    mock.patch.object(meshy, "call", fake), mock.patch.object(meshy, "STORE", d), \
                    mock.patch.object(meshy, "download", lambda url, out: got.append(url)), \
                    mock.patch.object(meshy, "outline"), mock.patch.object(meshy, "library", pictures), \
                    contextlib.redirect_stderr(io.StringIO()):
                meshy.main()
        return fake.sent[0], got

    def test_rig_reads_output_and_keeps_v1_skeleton(self):
        (method, path, body), got = self.run_step(["rig", "j", "--model", "{glb}"],
                                                  {"rigged_character_glb_url": "https://x/r.glb"})
        self.assertEqual((path, body["skeleton_template"], got), ("/rigging", "meshyrig", ["https://x/r.glb"]))
        self.assertNotIn("animation_type", body)

    def test_quadruped_rig(self):
        (_, _, body), _ = self.run_step(["rig", "j", "--model", "{glb}", "--quadruped"],
                                        {"rigged_character_glb_url": "https://x/r.glb"})
        self.assertEqual(body["animation_type"], "quadruped")
        self.assertNotIn("skeleton_template", body)

    def test_retexture_sends_texture_model_and_picture(self):
        (_, path, body), got = self.run_step(["retexture", "j", "--mesh", "{glb}", "--image-id", "x"],
                                             {"model_urls": {"glb": "https://x/t.glb"}})
        self.assertEqual((path, body["texture_model"], got), ("/retexture", "meshy-n1", ["https://x/t.glb"]))
        self.assertIn("texture_image_url", body)
        self.assertNotIn("ai_model", body)

    def test_text3d_is_one_call(self):
        with tempfile.TemporaryDirectory() as d:
            body_file = os.path.join(d, "b.json")
            open(body_file, "w").write('{"prompt": "a crate", "ai_model": "meshy-t2.5", "texture_model": "meshy-7", '
                                       '"_indemma": {"name": "a crate"}}')
            (_, path, body), got = self.run_step(["text3d", "j", "--body", body_file],
                                                 {"model_urls": {"glb": "https://x/c.glb"}})
        self.assertEqual((path, got), ("/text-to-3d", ["https://x/c.glb"]))
        self.assertNotIn("_indemma", body)
        commands = next(a for a in meshy.parser()._actions if a.dest == "command").choices
        self.assertNotIn("refine", commands)   # the two-step text-to-3D ends 2027-03-15


class Pictures(unittest.TestCase):
    def test_img_py_uses_the_one_sender(self):
        import img
        fake = FakeMeshy({"image_urls": ["https://x/0.png"]}, polls=1)
        with mock.patch.object(meshy, "call", fake), mock.patch.object(img, "add", lambda *a, **k: {"id": "p"}), \
                mock.patch.object(img, "index"), mock.patch("urllib.request.urlretrieve") as fetched, \
                contextlib.redirect_stderr(io.StringIO()):
            img.generate("p", "meshy", "nano-banana", "a crate", {"aspect_ratio": "1:1", "remove_background": False}, "text")
        method, path, body = fake.sent[0]
        self.assertEqual(path, "/text-to-image")
        self.assertNotIn("remove_background", body)
        self.assertEqual(body["background"], "opaque")
        self.assertEqual(fetched.call_args[0][0], "https://x/0.png")


if __name__ == "__main__":
    unittest.main()
