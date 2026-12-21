"""The cave shell's split tasks (PERF.78, bake/cave_shell/step.py Bake): a frame baked a room, a storey and a hidden way at a time, its tasks
ended in any order, gives what the frame made whole gives.

    python3 -m unittest tests.test_cave_shell_split
"""
import os
import pickle
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.cave_shell import step  # noqa: E402
from tests import cave_shell_table  # noqa: E402


def parted(inputs, last_first):
    """The frame of `inputs` baked by its smallest tasks in turn, the newest made ready first or the oldest."""
    with mock.patch.multiple(step, PLAN_ROOMS=1, ROOMS_PART=1), mock.patch.object(step.room_data, "frame_inputs", return_value=inputs):
        bake = step.Bake([inputs["frame"]], {inputs["frame"]: 1}, None, None, 0)
        ran = 0
        while bake.ready:
            at = (max if last_first else min)(range(len(bake.ready)), key=lambda i: bake.ready[i][1])
            _rank, _seq, key, (fn, args) = bake.ready.pop(at)
            bake.done(key, fn(*args), 0.0)
            ran += 1
        return laid_out(bake.frame(inputs["frame"])), ran


def laid_out(frame):
    """A frame's bytes, each storey's results in the order of their names: the step takes them by name."""
    prep, storeys = frame
    return pickle.dumps((prep, {storey: (sorted(part.items()), hidden) for storey, (part, hidden) in storeys.items()}), protocol=4)


class Split(unittest.TestCase):
    def test_a_frame_in_parts_ended_in_any_order_is_the_frame_made_whole(self):
        with tempfile.TemporaryDirectory() as folder:
            inputs = cave_shell_table.Table(folder).inputs(cave_shell_table.HOLLOW)
        whole = step.whole_task(inputs)
        most = max(whole[0]["members"].values())
        self.assertLessEqual(most, step.ROOMS_PART)
        self.assertGreater(most, 2)
        for last_first in (False, True):
            made, ran = parted(inputs, last_first)
            self.assertGreater(ran, sum(whole[0]["members"].values()) * 2)
            self.assertTrue(made == laid_out(whole), "the newest first" if last_first else "the oldest first")


if __name__ == "__main__":
    unittest.main()
