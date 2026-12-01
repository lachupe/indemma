"""bake/snapshots.py and bake/stage_bisect.py on made-up cases (FEAT.94 C): the context's pickle keeps the solve's closures,
a run folder records its snapshots and links the ones a --from-stage run starts from, pruning keeps what a kept run links to, and the
bisect places a failure at the first snapshot of its last run of failures."""
import dataclasses
import json
import os
import sys
import tempfile
import time
import unittest

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake import snapshots  # noqa: E402
from bake import stage_bisect  # noqa: E402

ORDER_UPTO_PLANES = list(snapshots.ORDER)


def make_closures(scale):
    table = {"a": 1.0}

    def laid(value):
        return value * scale + table["a"]

    def blended(value):
        return laid(value) + 1
    return laid, blended


@dataclasses.dataclass
class Ctx:
    args: object = None
    started: float = dataclasses.field(default_factory=time.time)
    stage_marks: list = dataclasses.field(default_factory=lambda: [("start", time.monotonic())])
    planes_dump: object = None
    rows: object = None
    width: object = None
    prior: object = None
    surface: object = None
    laid: object = None
    blended: object = None
    fine: object = None


class Args:
    out = None


class Snapshots(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        os.environ["MUME_BAKE_RUNS"] = self.dir.name

    def tearDown(self):
        os.environ.pop("MUME_BAKE_RUNS", None)
        self.dir.cleanup()

    def test_context_keeps_closures_and_fine(self):
        ctx = Ctx(args=Args(), rows=2, width=3, prior=[0.0] * 6)
        ctx.laid, ctx.blended = make_closures(2.0)
        ctx.fine = np.arange(12, dtype=np.float32).reshape(3, 4)
        ctx.stage_marks.append(("solve", ctx.stage_marks[0][1] + 5.0))
        run = snapshots.Run.new(["--out", "x"], "t")
        run.stage(ctx, "solve", 5.0)
        back = snapshots.load_ctx(Ctx, Args(), run.folder("solve"))
        self.assertEqual(back.laid(3.0), 7.0)
        self.assertEqual(back.blended(3.0), 8.0)
        self.assertTrue(np.array_equal(back.fine, ctx.fine))
        self.assertEqual(back.fine.dtype, np.float32)
        # the stages' own seconds survive the move of the clock
        self.assertAlmostEqual(back.stage_marks[1][1] - back.stage_marks[0][1], 5.0, places=3)

    def test_pixels_keep_their_image(self):
        import pickle
        from PIL import Image
        image = Image.new("F", (3, 2))
        image.putpixel((2, 1), 1.25)
        back = pickle.loads(pickle.dumps(snapshots.Pixels(image)))
        self.assertEqual(back[2, 1], 1.25)
        self.assertEqual(back[2, 1], image.load()[2, 1])

    def test_lambda_refused(self):
        ctx = Ctx(args=Args())
        ctx.laid = lambda v: v
        run = snapshots.Run.new([], "t")
        with self.assertRaises(Exception):
            run.stage(ctx, "solve", 0.0)

    def test_from_stage_links_parent_and_prune_keeps_it(self):
        ctx = Ctx(args=Args(), rows=1, width=2, prior=[1.0, 2.0])
        parent = snapshots.Run.new([], "parent")
        for name in ("read", "fit", "solve"):
            parent.stage(ctx, name, 0.0)
        snapshots.probe("solve.point", np.zeros((2, 2)))            # no active run: nothing
        self.assertEqual(len(parent.record["snapshots"]), 3)
        child = snapshots.Run.new([], "child", parent, "fit")
        self.assertEqual([e["name"] for e in child.record["snapshots"]], ["read", "fit"])
        self.assertTrue(os.path.islink(os.path.join(child.path, "01-fit")))
        snapshots.ACTIVE = child
        try:
            snapshots.probe("solve.point", np.ones((2, 2)))
        finally:
            snapshots.ACTIVE = None
        self.assertEqual(child.record["snapshots"][-1]["folder"], "02-solve.point")
        self.assertEqual(snapshots.find("solve").path, parent.path)
        os.utime(os.path.join(parent.path, "run.json"), (1, 1))
        snapshots.prune(1, say=lambda _m: None)
        self.assertTrue(os.path.isdir(parent.path), "a kept run links to it")
        os.remove(os.path.join(child.path, "00-read"))
        os.remove(os.path.join(child.path, "01-fit"))
        snapshots.prune(1, say=lambda _m: None)
        self.assertFalse(os.path.isdir(parent.path))

    def chain_run(self, name, own, parent=None, when=0, upto=None):
        """A run folder that owns the snapshots `own` and, like Run.new, first links `parent`'s up to `upto` (all without)."""
        path = os.path.join(self.dir.name, name)
        os.makedirs(path)
        entries = []
        if parent is not None:
            for entry in snapshots.Run.open(parent).record["snapshots"]:
                os.symlink(os.path.join(parent, entry["folder"]), os.path.join(path, entry["folder"]))
                entries.append(dict(entry, linked=True))
                if entry["name"] == upto:
                    break
        for stage in own:
            folder = "%02d-%s" % (len(entries), stage)
            os.makedirs(os.path.join(path, folder))
            entries.append({"name": stage, "folder": folder, "kind": "stage"})
        snapshots.Run(path, {"schema": 1, "snapshots": entries, "from": parent and {"run": parent}}).save()
        os.utime(os.path.join(path, "run.json"), (1000 + when, 1000 + when))
        return path

    def resolves(self, path):
        return all(os.path.exists(os.path.join(path, e["folder"])) for e in snapshots.Run.open(path).record["snapshots"])

    def test_prune_keeps_every_run_in_a_link_chain(self):
        """FIX.680 (s1128c): a land run from planes owns only planes; the next from planes links through it to the first. Following
        each link to its end protected the first and the last and pruned the run between, so both later runs' links dangled."""
        first = self.chain_run("a-land", ORDER_UPTO_PLANES, when=1)
        middle = self.chain_run("b-land", ["planes"], first, when=2, upto="write")
        last = self.chain_run("c-land", ["planes"], middle, when=3, upto="write")
        old = self.chain_run("0-unrelated", ["read"], when=0)
        snapshots.prune(1, say=lambda _m: None)
        self.assertTrue(all(os.path.isdir(p) for p in (first, middle, last)))
        self.assertTrue(self.resolves(last))
        self.assertFalse(os.path.isdir(old), "an unrelated old run is still reclaimed")

    def test_prune_keeps_the_runs_the_state_files_name(self):
        """A keep folder's verified release (state.json) and, while a release runs, the one it started from (state.json.running)
        survive however many newer runs there are."""
        root = os.path.join(self.dir.name, "keep", "runs")
        os.makedirs(root)
        os.environ["MUME_BAKE_RUNS"] = root
        self.dir_name, self.dir.name = self.dir.name, root
        try:
            land = self.chain_run("land", ["read", "fit"], when=1)
            world = self.chain_run("world", ["fine_field"], land, when=2)
            newer = [self.chain_run("new-%d" % i, ["read"], when=3 + i) for i in range(3)]
            state = os.path.join(os.path.dirname(root), "state.json")
            with open(state, "w") as handle:
                json.dump({"key": "k", "stage1": land, "stage2": world}, handle)
            snapshots.prune(1, say=lambda _m: None)
            self.assertTrue(os.path.isdir(land) and os.path.isdir(world) and self.resolves(world))
            self.assertFalse(os.path.isdir(newer[0]))
            os.replace(state, state + ".running")                 # release.sh: a release into the keep has started
            snapshots.prune(1, say=lambda _m: None)
            self.assertTrue(os.path.isdir(land) and os.path.isdir(world))
            os.remove(state + ".running")
            snapshots.prune(1, say=lambda _m: None)
            self.assertFalse(os.path.isdir(land) or os.path.isdir(world), "named by nothing: reclaimed")
        finally:
            self.dir.name = self.dir_name

    def test_same_flags(self):
        self.assertEqual(snapshots.same_flags(["--map", "m", "--out", "o", "--snapshots", "--snapshot-label", "x", "--from-stage=write", "--planes-faces=all"]),
                         ["--map", "m", "--planes-faces=all"])


class Bisect(unittest.TestCase):
    def test_last_run_of_failures(self):
        ok, bad = {"ok": True, "count": 0}, {"ok": False, "count": 3}
        rows = [("land", None), ("fine_field.stamped", {"pits": ok, "doors": bad}), ("fine_field", {"pits": bad, "doors": bad}),
                ("write", {"pits": ok, "doors": ok}), ("planes.tiles", {"pits": bad, "doors": ok}), ("planes", {"pits": bad, "doors": ok})]
        verdicts = stage_bisect.bisect(rows, ["pits", "doors", "banks"])
        self.assertEqual(verdicts["pits"]["verdict"], "fails")
        self.assertEqual(verdicts["pits"]["appears_at"], "planes.tiles")
        self.assertEqual(verdicts["pits"]["after"], "write")
        self.assertEqual(verdicts["doors"]["verdict"], "passes")
        self.assertEqual(verdicts["banks"]["verdict"], "not measured")

    def test_reads_verify_records(self):
        records = [{"check": "doors", "ok": True, "count": 0, "line": "the portals' doors: 0 of 12 off []"},
                   {"check": "pits", "ok": False, "count": 4, "line": "pits: 4 unsaid"},
                   {"check": "statements", "ok": True, "count": 0, "line": "the hand's statements: 25 held, 0 not []"},
                   {"check": None, "ok": True, "count": None, "line": "sha256 matches"},
                   {"check": "banks", "ok": True, "count": 13, "line": "sheets ending on a cell line (13.0%)", "share": 13.0}]
        from bake import verify
        verify.verify_fine, saved = lambda _folder, ledges_file=None, quiet=False: records, verify.verify_fine
        try:
            found = stage_bisect.checks_of("unused", banks_max=10.0)
        finally:
            verify.verify_fine = saved
        self.assertTrue(found["doors"]["ok"])
        self.assertFalse(found["pits"]["ok"])
        self.assertEqual(found["pits"]["count"], 4)
        self.assertEqual(found["statements"]["count"], 0)
        self.assertEqual(found["doors"]["count"], 0)
        self.assertFalse(found["banks"]["ok"])
        self.assertEqual(found["banks"]["share"], 13.0)
        self.assertNotIn(None, found)


if __name__ == "__main__":
    unittest.main()
