"""The topic landing's bake (tools/bake_from.py, tools/land.sh --bake-from=OUT): a preview bake stands for the release only when it is
a land bake at the tip being landed, on a clean tracked tree, verified, and fresh against the merge result; adopt copies exactly the
outputs its manifest names and holds them by sum. Small temporary folders, no bake.

    python3 -m unittest tests.test_bake_from
"""
# guards: tools/land.sh tools/land_package.sh tools/preview_bake.sh
import hashlib
import json
import os
import subprocess
import sys
import tempfile
import unittest

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)

import bake_from  # noqa: E402
from bake import stale  # noqa: E402

TIP = "a" * 40
FRESH = {"fresh": True, "key": "k", "reason": "fresh", "inputs": []}


def fresh(_folder, _arguments):
    return FRESH


def sha(data):
    return hashlib.sha256(data).hexdigest()


class Refusals(unittest.TestCase):
    def setUp(self):
        self.out = tempfile.mkdtemp(prefix="bake-from-test-")
        self.addCleanup(lambda: subprocess.run(["rm", "-rf", self.out]))
        self.stamp(head=TIP, steps="land", tracked=bake_from.EMPTY, built="100")
        self.verified(head=TIP, built="100", world_verify="yes")

    def stamp(self, **fields):
        self.write(bake_from.STAMP, fields)

    def verified(self, **fields):
        self.write(bake_from.VERIFIED, fields)

    def write(self, name, fields):
        with open(os.path.join(self.out, name), "w") as handle:
            handle.write("".join("%s=%s\n" % item for item in fields.items()))

    def said(self, status=fresh, merged=lambda _tip: True, descends=lambda _head, _tip: False):
        return bake_from.refusals(self.out, TIP, None, status=status, merged=merged, descends=descends)

    def test_a_verified_land_bake_at_the_tip_and_fresh_stands(self):
        self.assertEqual(self.said(), [])

    def test_a_bake_at_another_head_is_refused(self):
        self.stamp(head="b" * 40, steps="land", tracked=bake_from.EMPTY, built="100")
        self.verified(head="b" * 40, built="100", world_verify="yes")
        self.assertTrue(any("branch tip being landed" in line for line in self.said()), self.said())

    def test_a_bake_at_an_earlier_commit_of_the_tip_stands_while_fresh(self):
        self.stamp(head="b" * 40, steps="land", tracked=bake_from.EMPTY, built="100")
        self.verified(head="b" * 40, built="100", world_verify="yes")
        self.assertEqual(self.said(descends=lambda _head, _tip: True), [])
        moved = {"fresh": False, "key": "k", "inputs": ["bake/road_surfaces.py"], "reason": "stale from read: bake/road_surfaces.py"}
        self.assertTrue(any("a bake input moved" in line for line in self.said(status=lambda _f, _a: moved, descends=lambda _h, _t: True)))

    def test_a_bake_on_a_dirty_tracked_tree_is_refused(self):
        self.stamp(head=TIP, steps="land", tracked=sha(b"diff --git a/x b/x\n"), built="100")
        self.assertTrue(any("uncommitted tracked changes" in line for line in self.said()), self.said())

    def test_a_stamp_without_the_tracked_hash_is_refused(self):
        self.stamp(head=TIP, steps="land", built="100")
        self.assertTrue(any("records no tracked diff" in line for line in self.said()), self.said())

    def test_no_verify_record_is_refused(self):
        os.remove(os.path.join(self.out, bake_from.VERIFIED))
        self.assertTrue(any("--verify" in line for line in self.said()), self.said())

    def test_a_verify_of_an_earlier_bake_is_refused(self):
        self.verified(head=TIP, built="99", world_verify="yes")
        self.assertTrue(any("of another bake" in line for line in self.said()), self.said())

    def test_a_verify_without_the_land_check_is_refused(self):
        self.verified(head=TIP, built="100", world_verify="no")
        self.assertTrue(any("world_bake.py --verify" in line for line in self.said()), self.said())

    def test_a_bake_of_some_steps_only_is_refused(self):
        self.stamp(head=TIP, steps="edges,sides", tracked=bake_from.EMPTY, built="100")
        self.assertTrue(any("not a full land bake" in line for line in self.said()), self.said())

    def test_a_tip_not_merged_is_refused(self):
        self.assertTrue(any("not in HEAD" in line for line in self.said(merged=lambda _tip: False)))

    def test_a_bake_input_moved_on_main_is_refused(self):
        moved = {"fresh": False, "key": "k", "inputs": ["data/overlays/regions.json"], "reason": "stale from read: data/overlays/regions.json"}
        said = self.said(status=lambda _f, _a: moved)
        self.assertTrue(any("a bake input moved" in line and "regions.json" in line for line in said), said)

    def test_no_stamp_is_refused_alone(self):
        os.remove(os.path.join(self.out, bake_from.STAMP))
        self.assertEqual(len(self.said()), 1)


class AgainstTheTree(unittest.TestCase):
    """bake/stale.py's own answer on OUT's manifest: the record of the tree as it is stands, one input moved does not."""
    @classmethod
    def setUpClass(cls):
        cls.now = stale.current()

    def check(self, record):
        with tempfile.TemporaryDirectory() as out:
            with open(os.path.join(out, "manifest.json"), "w") as handle:
                json.dump(dict(record, key="k", outputs={}), handle)
            for name, fields in ((bake_from.STAMP, {"head": TIP, "steps": "land", "tracked": bake_from.EMPTY, "built": "1"}),
                                 (bake_from.VERIFIED, {"head": TIP, "built": "1", "world_verify": "yes"})):
                with open(os.path.join(out, name), "w") as handle:
                    handle.write("".join("%s=%s\n" % item for item in fields.items()))
            return bake_from.refusals(out, TIP, None, merged=lambda _tip: True)

    def test_the_tree_as_baked_stands(self):
        self.assertEqual(self.check(self.now), [])

    def test_an_input_main_moved_is_named(self):
        record = json.loads(json.dumps(self.now))
        name = sorted(n for n in record["inputs"] if not n.startswith("arg:"))[0]
        record["inputs"][name] = "an older sum"
        said = self.check(record)
        self.assertTrue(any("a bake input moved" in line and name in line for line in said), said)


class Adopt(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="bake-from-adopt-")
        self.addCleanup(lambda: subprocess.run(["rm", "-rf", self.tmp]))
        self.out, self.world, self.trials = (os.path.join(self.tmp, n) for n in ("out", "world", "trials"))
        os.makedirs(self.out)
        os.makedirs(self.world)
        self.files = {"world.json": b"{}\n", "height.bin": b"\x01\x02"}
        for name, data in self.files.items():
            with open(os.path.join(self.out, name), "wb") as handle:
                handle.write(data)
        self.record = {"key": "k", "outputs": {n: {"sha256": sha(d), "bytes": len(d)} for n, d in self.files.items()}}
        with open(os.path.join(self.out, "manifest.json"), "w") as handle:
            json.dump(self.record, handle)

    def adopt(self):
        return bake_from.adopt(self.out, self.world, say=lambda _m: None, trials=self.trials)

    def test_the_outputs_and_the_manifest_are_copied_and_held(self):
        with open(os.path.join(self.world, "bake.json"), "w") as handle:
            handle.write("recipe")      # not an output: left as it is
        self.assertEqual(self.adopt(), [])
        for name, data in self.files.items():
            with open(os.path.join(self.world, name), "rb") as handle:
                self.assertEqual(handle.read(), data)
        with open(os.path.join(self.world, "manifest.json")) as handle:
            self.assertEqual(json.load(handle), self.record)
        with open(os.path.join(self.world, "bake.json")) as handle:
            self.assertEqual(handle.read(), "recipe")

    def test_an_output_off_its_sum_copies_nothing(self):
        with open(os.path.join(self.out, "height.bin"), "wb") as handle:
            handle.write(b"other")
        self.assertTrue(self.adopt())
        self.assertEqual(os.listdir(self.world), [])

    def test_a_missing_output_copies_nothing(self):
        os.remove(os.path.join(self.out, "world.json"))
        self.assertTrue(any("lacks outputs" in line for line in self.adopt()))
        self.assertEqual(os.listdir(self.world), [])

    def test_a_link_in_the_world_is_replaced_not_written_through(self):
        elsewhere = os.path.join(self.tmp, "store-file")
        with open(elsewhere, "wb") as handle:
            handle.write(b"store")
        os.symlink(elsewhere, os.path.join(self.world, "height.bin"))
        self.assertEqual(self.adopt(), [])
        self.assertFalse(os.path.islink(os.path.join(self.world, "height.bin")))
        with open(elsewhere, "rb") as handle:
            self.assertEqual(handle.read(), b"store")

    def test_the_trial_keeps_reading_facts_come_along(self):
        keep = os.path.join(self.trials, "preview-x")
        os.makedirs(keep)
        with open(os.path.join(keep, "state.json"), "w") as handle:
            json.dump({"key": "k"}, handle)
        with open(os.path.join(keep, "reading_facts.json"), "w") as handle:
            handle.write("facts")
        self.assertEqual(self.adopt(), [])
        with open(os.path.join(self.world, "reading_facts.json")) as handle:
            self.assertEqual(handle.read(), "facts")


class Usage(unittest.TestCase):
    def test_land_refuses_a_folder_without_a_preview_stamp(self):
        with tempfile.TemporaryDirectory() as empty:
            done = subprocess.run([os.path.join(ROOT, "tools/land.sh"), "--session=t", "--bake-from=" + empty], cwd=ROOT,
                                  capture_output=True, text=True)
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
        self.assertIn("preview.stamp", done.stderr)

    def test_a_package_from_a_preview_takes_one_branch(self):
        with tempfile.TemporaryDirectory() as out:
            open(os.path.join(out, "preview.stamp"), "w").close()
            done = subprocess.run([os.path.join(ROOT, "tools/land_package.sh"), "t", "--bake-from=" + out, "one", "two"], cwd=ROOT,
                                  capture_output=True, text=True)
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
        self.assertIn("one branch", done.stderr)


if __name__ == "__main__":
    unittest.main()
