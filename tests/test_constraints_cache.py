"""The whole map's constraints are built once per distinct input and code (bake/constraints_cache.py, FEAT.223 J2).

    python3 -m unittest tests.test_constraints_cache
"""
import os
import pickle
import re
import shutil
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
from bake import constraints_cache as cc, surface_bake as sb
from bake.shared import surface_resume  # noqa: E402


def room(i, x, y, f):
    return {"id": i, "x": x, "y": y, "terrain": "FIELD", "f": f, "exits": [], "sides": "FFFF", "name": "A Field"}


def inputs(moved=None):
    box = {"west": 0, "east": 23, "south": 0, "north": 7}
    return sb.synthetic(box, [room(str(x), x + (1 if moved == x else 0), 3, 10.0 + 0.3 * x) for x in range(6, 14)], land=10.0)


class Cache(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.mkdtemp(prefix="constraints-")
        self.addCleanup(shutil.rmtree, self.folder, True)
        self.addCleanup(os.environ.pop, cc.ENV, None)
        cc.announce(self.folder, None)
        self.builds = 0
        real = sb.build_constraints

        def counted(*a, **k):
            self.builds += 1
            return real(*a, **k)
        patch = mock.patch.object(sb, "build_constraints", counted)
        patch.start()
        self.addCleanup(patch.stop)

    def take(self, inp, caller="surface"):
        return sb.constraints(inp, 1, lambda m: None, caller)

    def test_the_second_call_reads_back_what_the_first_built(self):
        # (compared value by value, canonically: a pickle of the whole also records which objects a build happened to share, e.g. a string
        # an earlier build interned, which a read back does not, with the same values)
        built = surface_resume.value_bytes(self.take(inputs()).snapshot())
        again = self.take(inputs(), "paint_stage")
        self.assertEqual(self.builds, 1)
        self.assertEqual(surface_resume.value_bytes(again.snapshot()), built)

    def test_the_ledges_are_not_read(self):
        self.take(inputs())
        other = inputs()
        other["ledges"] = [{"x": 1}]
        self.take(other, "room_planes")
        self.assertEqual(self.builds, 1)

    def test_a_consumer_that_mutates_its_copy_changes_no_other(self):
        first = self.take(inputs())
        first.plates[0]["f"] += 5.0
        first.plates.clear()
        second = self.take(inputs(), "land_features")
        direct = sb.build_constraints(inputs(), 1, lambda m: None)
        self.assertEqual(pickle.dumps(second.snapshot()), pickle.dumps(direct.snapshot()))

    def test_a_moved_room_builds_again(self):
        self.take(inputs())
        self.take(inputs(moved=8))
        self.assertEqual(self.builds, 2)

    def test_a_code_change_builds_again(self):
        self.take(inputs())
        real = surface_resume.key_parts

        def edited(label, values, files=(), code=None):
            parts = real(label, values, files, code)
            parts["code bake/surface_bake.py"] = "edited"
            return parts
        with mock.patch.object(surface_resume, "key_parts", edited):
            self.take(inputs())
        self.assertEqual(self.builds, 2)

    def test_no_folder_builds_every_time(self):
        os.environ.pop(cc.ENV)
        self.take(inputs())
        self.take(inputs())
        self.assertEqual(self.builds, 2)


class OnePath(unittest.TestCase):
    def test_no_stage_calls_build_constraints_for_the_whole_map(self):
        # the windows' (planes_faces_stage: sub_inputs) and the cache's own call are the only direct ones
        found = []
        for sub in ("bake", "tools"):
            for name in sorted(os.listdir(os.path.join(ROOT, sub))):
                if name.endswith(".py") and name != "constraints_cache.py":
                    with open(os.path.join(ROOT, sub, name), encoding="utf-8") as handle:
                        found += ["%s/%s" % (sub, name) for line in handle if re.search(r"(?<!def )\bbuild_constraints\(.*caller=", line) and "\"\"\"" not in line]
        self.assertEqual(found, [])


if __name__ == "__main__":
    unittest.main()
