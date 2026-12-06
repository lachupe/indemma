"""bake/snapshots.py on made-up cases (FEAT.94 C): the context's pickle keeps the solve's closures, and a run folder records its
snapshots and links the ones a --from-stage run starts from."""
import dataclasses
import os
import sys
import tempfile
import time
import unittest

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake import snapshots  # noqa: E402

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

    def test_from_stage_links_parent(self):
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

    def test_same_flags(self):
        self.assertEqual(snapshots.same_flags(["--map", "m", "--out", "o", "--snapshots", "--snapshot-label", "x", "--from-stage=write", "--planes-faces=all"]),
                         ["--map", "m", "--planes-faces=all"])


if __name__ == "__main__":
    unittest.main()
