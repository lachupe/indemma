"""The cave shell's split tasks (PERF.78, bake/cave_shell/step.py Bake): a frame baked a room, a storey and a hidden way at a time, its tasks
ended in any order, gives what the step's own cuts give.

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


def parted(inputs, last_first, most):
    """(its bytes, its members a storey, how many tasks ran) of the frame of `inputs` baked by tasks of at most `most` rooms in turn, the newest
    made ready first or the oldest."""
    with mock.patch.multiple(step, PLAN_ROOMS=most, ROOMS_PART=most), mock.patch.object(step.room_data, "frame_inputs", return_value=inputs):
        bake = step.Bake([inputs["frame"]], {inputs["frame"]: 1}, None, None)
        ran = 0
        while bake.ready:
            at = (max if last_first else min)(range(len(bake.ready)), key=lambda i: bake.ready[i][1])
            _rank, _seq, key, (fn, args) = bake.ready.pop(at)
            bake.done(key, fn(*args), 0.0)
            ran += 1
        frame = bake.frame(inputs["frame"])
        return laid_out(frame), frame[0]["members"], ran


def laid_out(frame):
    """A frame's bytes, each storey's results in the order of their names: the step takes them by name."""
    prep, storeys = frame
    return pickle.dumps((prep, {storey: (sorted(part.items()), hidden) for storey, (part, hidden) in storeys.items()}), protocol=4)


class Split(unittest.TestCase):
    def test_a_frame_in_parts_ended_in_any_order_is_the_frame_in_whole_storeys(self):
        with tempfile.TemporaryDirectory() as folder:
            inputs = cave_shell_table.Table(folder).inputs(cave_shell_table.HOLLOW)
        whole, members, few = parted(inputs, False, step.ROOMS_PART)
        most = max(members.values())
        self.assertLessEqual(most, step.ROOMS_PART)
        self.assertGreater(most, 2)
        for last_first in (False, True):
            made, _members, ran = parted(inputs, last_first, 1)
            self.assertGreater(ran, sum(members.values()) * 2)
            self.assertGreater(ran, few)
            self.assertTrue(made == whole, "the newest first" if last_first else "the oldest first")


if __name__ == "__main__":
    unittest.main()
