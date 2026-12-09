"""bake/place.py: a finished release folder into its place, its outputs only, manifest.json and verified.json last."""
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import place  # noqa: E402


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as handle:
        handle.write(text)


def read(path):
    with open(path) as handle:
        return handle.read()


class Place(unittest.TestCase):
    def test_outputs_go_in_stamp_last_and_the_rest_stays(self):
        with tempfile.TemporaryDirectory() as tmp:
            release, target = os.path.join(tmp, "release"), os.path.join(tmp, "world")
            for name in ("height.bin", "world.json", "manifest.json", "verified.json", "stray.txt"):
                write(os.path.join(release, name), "new " + name)
            for name in ("height.bin", "verified.json", "exits.json"):
                write(os.path.join(target, name), "old " + name)
            order = []
            real = os.replace
            with mock.patch.object(place.os, "replace", side_effect=lambda a, b: (order.append(os.path.basename(b)), real(a, b))):
                placed = place.place(release, target)
            self.assertEqual(order[-2:], ["manifest.json", "verified.json"])
            self.assertEqual(placed, order)
            self.assertNotIn("stray.txt", placed)
            self.assertEqual(read(os.path.join(target, "height.bin")), "new height.bin")
            self.assertEqual(read(os.path.join(target, "exits.json")), "old exits.json")
            self.assertFalse(os.path.exists(os.path.join(target, "stray.txt")))
            self.assertFalse(os.path.exists(os.path.join(target, place.NEXT)))

    def test_an_output_named_no_more_goes(self):
        with tempfile.TemporaryDirectory() as tmp:
            release, target = os.path.join(tmp, "release"), os.path.join(tmp, "world")
            for name in ("height.bin", "manifest.json"):
                write(os.path.join(release, name), "{}")
            write(os.path.join(target, "manifest.json"), '{"outputs": {"old_name.json": {}, "height.bin": {}, "gone.json": {}}}')
            for name in ("old_name.json", "height.bin", "exits.json"):
                write(os.path.join(target, name), "old " + name)
            place.place(release, target)
            self.assertFalse(os.path.exists(os.path.join(target, "old_name.json")))
            self.assertEqual(read(os.path.join(target, "exits.json")), "old exits.json")
            self.assertEqual(read(os.path.join(target, "height.bin")), "{}")

    def test_a_crash_leaves_no_stamp(self):
        with tempfile.TemporaryDirectory() as tmp:
            release, target = os.path.join(tmp, "release"), os.path.join(tmp, "world")
            for name in ("height.bin", "manifest.json", "verified.json"):
                write(os.path.join(release, name), name)
            write(os.path.join(target, "verified.json"), "old")
            real = os.replace

            def fail_at_manifest(a, b):
                if b.endswith("manifest.json"):
                    raise OSError("killed")
                return real(a, b)
            with mock.patch.object(place.os, "replace", side_effect=fail_at_manifest), self.assertRaises(OSError):
                place.place(release, target)
            self.assertFalse(os.path.exists(os.path.join(target, "verified.json")))

    def test_a_killed_places_leftovers_do_not_stop_the_next(self):
        with tempfile.TemporaryDirectory() as tmp:
            release, target = os.path.join(tmp, "release"), os.path.join(tmp, "world")
            for name in ("height.bin", "manifest.json", "verified.json"):
                write(os.path.join(release, name), "new " + name)
            write(os.path.join(target, place.NEXT, "world.json"), "half copied")
            placed = place.place(release, target)
            self.assertEqual(placed, ["height.bin", "manifest.json", "verified.json"])
            self.assertFalse(os.path.exists(os.path.join(target, place.NEXT)))
            self.assertFalse(os.path.exists(os.path.join(target, "world.json")))

    def test_a_folder_without_a_manifest_is_refused(self):
        with tempfile.TemporaryDirectory() as tmp:
            write(os.path.join(tmp, "release", "height.bin"), "x")
            with self.assertRaises(SystemExit):
                place.place(os.path.join(tmp, "release"), os.path.join(tmp, "world"))


if __name__ == "__main__":
    unittest.main()
