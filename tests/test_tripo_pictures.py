"""tripo.py image and views: the request each sends, its price guard, and that a paid picture is filed and never written over
(no request leaves the machine)."""
from pathlib import Path
import io
import os
import sys
import tempfile
import unittest
import urllib.error
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools" / "tripo"))
sys.path.insert(0, str(ROOT / "tools"))

import tripo  # noqa: E402


class Pictures(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder = folder.name
        self.sent = []
        self.shelf = mock.Mock()
        self.output = {"generated_image_url": "https://x/a.png"}

    def do(self, *argv):
        def fake_run(job, step, path, body, shown=None, dry=False):
            self.sent.append((path, body))
            return {"task_id": "t", "credits_consumed": 10, "output": self.output}

        def fetch(url, out):
            Path(out).write_bytes(url.encode())

        with mock.patch.object(sys, "argv", ["tripo.py"] + list(argv)), mock.patch.object(tripo, "run", fake_run), \
                mock.patch.object(tripo, "job_dir", lambda job: self.folder), mock.patch.object(tripo, "library", lambda: self.shelf), \
                mock.patch.object(tripo, "upload", lambda file: "token:" + os.path.basename(file)), \
                mock.patch.object(tripo.urllib.request, "urlretrieve", fetch):
            tripo.main()
        return self.sent[-1]

    def reference(self, name="a.png"):
        file = os.path.join(self.folder, name)
        Path(file).write_bytes(b"x")
        return file

    def test_words_alone(self):
        path, body = self.do("image", "j", "--prompt", "an oak door")
        self.assertEqual(path, "/generation/text-to-image")
        self.assertEqual((body["model"], body["quality"], body["size"]), ("chat_image_2.5_sunburst", "medium", "2048x2048"))

    def test_seedream_gets_no_quality(self):
        self.assertNotIn("quality", self.do("image", "j", "--prompt", "an oak door", "--model", "seedream_v5")[1])

    def test_one_reference_is_input_and_two_are_inputs(self):
        one = self.do("image", "j", "--prompt", "p", "--ref", self.reference())
        self.assertEqual((one[0], one[1]["input"]), ("/generation/image-to-image", "token:a.png"))
        two = self.do("image", "j", "--prompt", "p", "--ref", self.reference(), "--ref", self.reference("b.png"))
        self.assertEqual(two[1]["inputs"], ["token:a.png", "token:b.png"])

    def test_a_dear_picture_is_refused_unless_agreed(self):
        with self.assertRaises(SystemExit):
            self.do("image", "j", "--prompt", "p", "--quality", "high")
        self.assertEqual(self.sent, [])
        self.assertEqual(self.do("image", "j", "--prompt", "p", "--quality", "high", "--dear")[1]["quality"], "high")

    def test_prices(self):
        self.assertEqual(tripo.picture_price("seedream_v4", "2048x2048", "medium"), 5)
        self.assertEqual(tripo.picture_price("chat_image_2.5_flare", "2048x2048", "medium"), 10)
        self.assertEqual(tripo.picture_price("chat_image_2", "3840x2160", "medium"), 15)

    def test_a_second_picture_leaves_the_first(self):
        self.do("image", "j", "--prompt", "p")
        self.do("image", "j", "--prompt", "p")
        self.assertTrue(os.path.exists(os.path.join(self.folder, "picture.png")))
        self.assertTrue(os.path.exists(os.path.join(self.folder, "picture-2.png")))
        self.assertEqual(self.shelf.add.call_count, 2)

    def test_views_files_the_four_sides(self):
        self.output = {"generate_multiview_image": {side + "_view_url": "https://x/" + side for side in tripo.SIDES}}
        self.assertEqual(self.do("views", "j", "--image", self.reference(), "--image-id", "things/mob/x")[0], "/generation/image-to-multiview")
        self.assertEqual([call.args[0] for call in self.shelf.add.call_args_list], ["things/mob/x-" + side for side in tripo.SIDES])


class Record(unittest.TestCase):
    def test_no_download_link_is_kept(self):
        kept = []
        task = {"task_id": "t", "status": "success", "output": {"generate_multiview_image": {"front_view_url": "https://x/a"}, "topology": "quad"}}
        with mock.patch.object(tripo, "call", lambda method, path, body=None: dict(task, balance=1)), \
                mock.patch.object(tripo, "log", lambda job, entry: kept.append(entry)):
            tripo.run("j", "views", "/generation/image-to-multiview", {})
        self.assertEqual(kept[0]["output"], {"topology": "quad"})


class Waiting(unittest.TestCase):
    def test_a_busy_account_is_waited_for_and_another_error_is_not(self):
        def error(code):
            return urllib.error.HTTPError("u", code, "m", {}, io.BytesIO(b"{}"))

        good = mock.MagicMock()
        good.__enter__.return_value.read.return_value = b'{"code": 0, "data": {"task_id": "t"}}'
        with mock.patch.object(tripo, "key", lambda: "k"), mock.patch.object(tripo.time, "sleep"):
            with mock.patch.object(tripo.urllib.request, "urlopen", side_effect=[error(429), good]):
                self.assertEqual(tripo.call("POST", "/generation/text-to-image", {})["task_id"], "t")
            with mock.patch.object(tripo.urllib.request, "urlopen", side_effect=[error(502), good]) as sent, self.assertRaises(SystemExit):
                tripo.call("POST", "/generation/text-to-image", {})
            self.assertEqual(sent.call_count, 1)


if __name__ == "__main__":
    unittest.main()
