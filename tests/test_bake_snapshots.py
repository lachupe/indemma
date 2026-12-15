"""bake/shared/snapshots.py on made-up cases (FEAT.94 C): the context's pickle keeps plain values and refuses a local function, and a run
folder records its snapshots and links the ones a --from-stage run starts from."""
import contextlib
import dataclasses
import io
import os
from pathlib import Path
import sys
import tempfile
import time
from types import SimpleNamespace
import unittest
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "tools"))

from bake.shared import snapshots  # noqa: E402
from bake import world_bake  # noqa: E402

ORDER_UPTO_PLANES = list(snapshots.ORDER)


def make_local(scale):
    def scaled(value):
        return value * scale
    return scaled


@dataclasses.dataclass
class Ctx:
    args: object = None
    started: float = dataclasses.field(default_factory=time.time)
    stage_marks: list = dataclasses.field(default_factory=lambda: [("start", time.monotonic())])
    planes_dump: object = None
    reads: object = None
    rows: object = None
    width: object = None
    prior: object = None
    surface: object = None
    land_inputs: object = None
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

    def test_context_keeps_values_and_fine(self):
        ctx = Ctx(args=Args(), rows=2, width=3, prior=[0.0] * 6)
        ctx.land_inputs = {"prior": ctx.prior, "texels": 2}
        ctx.fine = np.arange(12, dtype=np.float32).reshape(3, 4)
        ctx.stage_marks.append(("solve", ctx.stage_marks[0][1] + 5.0))
        run = snapshots.Run.new(["--out", "x"], "t")
        run.stage(ctx, "solve", 5.0)
        back = snapshots.load_ctx(Ctx, Args(), run.folder("solve"))
        self.assertEqual(back.land_inputs, {"prior": [0.0] * 6, "texels": 2})
        self.assertIs(back.land_inputs["prior"], back.prior)
        self.assertTrue(np.array_equal(back.fine, ctx.fine))
        self.assertEqual(back.fine.dtype, np.float32)
        self.assertAlmostEqual(back.stage_marks[1][1] - back.stage_marks[0][1], 5.0, places=3)

    def test_context_leaves_the_process_recording_and_scratch(self):
        from bake.shared import reads
        ctx = Ctx(args=Args(), reads=reads.Recording(), planes_dump="scratch/surface_inputs.pkl")
        ctx.reads.add("f", __file__)
        run = snapshots.Run.new(["--out", "x"], "t")
        run.stage(ctx, "solve", 1.0)
        back = snapshots.load_ctx(Ctx, Args(), run.folder("solve"))
        self.assertIsNone(back.reads)
        self.assertIsNone(back.planes_dump)

    def test_pixels_keep_their_image(self):
        import pickle
        from PIL import Image
        image = Image.new("F", (3, 2))
        image.putpixel((2, 1), 1.25)
        back = pickle.loads(pickle.dumps(snapshots.Pixels(image)))
        self.assertEqual(back[2, 1], 1.25)
        self.assertEqual(back[2, 1], image.load()[2, 1])

    def test_local_function_refused(self):
        for local in (lambda v: v, make_local(2.0)):
            ctx = Ctx(args=Args())
            ctx.land_inputs = {"made": local}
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

    def test_from_stage_names_the_child_before_its_first_snapshot(self):
        source = Path(self.dir.name, "source")
        source.mkdir()
        parent = snapshots.Run.new([], "parent")
        parent.stage(world_bake.BakeContext(SimpleNamespace(out=source)), "write", 0.0)
        out = str(Path(self.dir.name, "output"))
        args = SimpleNamespace(
            from_stage="planes", snapshot_run=parent.path, snapshots=True, snapshot_label="child",
            out=out, planes_faces="off", surface="off",
        )
        argv = ["--from-stage=planes", "--snapshot-run", parent.path, "--snapshots", "--out", out]
        log = io.StringIO()
        prefix = "  snapshot run: "

        def planes_stage(_ctx):
            run_paths = [line.removeprefix(prefix) for line in log.getvalue().splitlines() if line.startswith(prefix)]
            self.assertEqual(len(run_paths), 1)
            child_path = run_paths[0]
            self.assertNotEqual(child_path, parent.path)
            restart = snapshots.find("write", child_path)
            self.assertIsNotNone(restart)
            self.assertEqual(restart.path, child_path)
            self.assertEqual(restart.record["from"], {"run": parent.path, "stage": "write"})
            self.assertEqual(
                [(entry["name"], entry["linked"]) for entry in restart.record["snapshots"]],
                [("write", True)],
            )
            return 1

        stages = (*world_bake.STAGES[:-1], planes_stage)
        with (
            mock.patch.object(world_bake, "STAGES", stages),
            mock.patch.object(world_bake.bake_inputs, "input_sums", return_value={}),
            contextlib.redirect_stdout(log),
        ):
            self.assertEqual(world_bake.bake_from(args, argv, []), 1)

    def test_same_flags(self):
        self.assertEqual(snapshots.same_flags(["--map", "m", "--out", "o", "--snapshots", "--snapshot-label", "x", "--from-stage=write", "--planes-faces=all"]),
                         ["--map", "m", "--planes-faces=all"])

    def test_store_snapshot_round_trip_chunks_and_prunes(self):
        from bake.shared.store import Store
        store_path = os.path.join(self.dir.name, "snap.sqlite")
        ctx = world_bake.BakeContext(SimpleNamespace(out=self.dir.name))
        ctx.stage_marks = [("start", 10.0), ("land", 14.5)]
        ctx.rooms = {1: {"name": "a" * 500}}
        nbytes, nchunks = snapshots.put_store_snapshot(store_path, "land", ctx, ["--map", "m"], chunk_bytes=128)
        self.assertGreater(nchunks, 2)
        self.assertGreater(nbytes, 256)
        loaded, meta = snapshots.load_store_snapshot(store_path, "land", world_bake.BakeContext, SimpleNamespace(out="other"))
        self.assertEqual(loaded.rooms, ctx.rooms)
        self.assertEqual(meta["argv"], ["--map", "m"])
        with self.assertRaises(LookupError):
            snapshots.load_store_snapshot(store_path, "solve", world_bake.BakeContext, SimpleNamespace(out="other"))
        ctx.rooms = {1: {"name": "b"}}
        _, fewer = snapshots.put_store_snapshot(store_path, "land", ctx, ["--map", "m"], chunk_bytes=4096)
        self.assertEqual(fewer, 1)
        store = Store(store_path, create=False)
        try:
            self.assertEqual(sorted(store.reader().keys(snapshots.STORE_KIND)), ["ctx:0", "meta"])
        finally:
            store.close()

    def test_store_snapshot_writer_is_accepted_deterministic_and_refuses_corrupt_chunks(self):
        from bake import bake_store_driver
        from bake.shared.store import Store
        self.assertTrue(bake_store_driver.recipe_writer(snapshots.STORE_BY))
        store_path = os.path.join(self.dir.name, "det.sqlite")
        ctx1 = world_bake.BakeContext(SimpleNamespace(out=self.dir.name))
        ctx1.stage_marks = [("start", 10.0), ("land", 14.5)]
        ctx1.started = 100.0
        ctx1.rooms = {1: {"name": "hall"}}
        ctx2 = world_bake.BakeContext(SimpleNamespace(out=self.dir.name))
        ctx2.stage_marks = [("start", 99.0), ("land", 120.2)]
        ctx2.started = 5000.0
        ctx2.rooms = {1: {"name": "hall"}}
        self.assertEqual(snapshots.ctx_bytes(ctx1, deterministic=True), snapshots.ctx_bytes(ctx2, deterministic=True))
        snapshots.put_store_snapshot(store_path, "land", ctx1, ["--map", "m"], chunk_bytes=64)
        store = Store(store_path)
        try:
            with store.tx() as tx:
                tx.remove(snapshots.STORE_KIND, "ctx:0", snapshots.STORE_BY)
        finally:
            store.close()
        with self.assertRaises(LookupError):
            snapshots.load_store_snapshot(store_path, "land", world_bake.BakeContext, SimpleNamespace(out="other"))


if __name__ == "__main__":
    unittest.main()
