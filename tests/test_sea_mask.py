"""bake/land/sea.py: the sea is the water texels joined four ways to the box's edge through water, lakes and rivers apart, the same
texels a walk from the edge over water reaches.

    python3 -m unittest tests.test_sea_mask
"""
import collections
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake.land import sea  # noqa: E402


def walked(classes, width, height):
    """The texels a four-way walk from every edge texel over water reaches."""
    water = [classes[i * 4 + 2] >= sea.WATER for i in range(width * height)]
    out = bytearray(width * height)
    queue = collections.deque(y * width + x for y in range(height) for x in range(width) if y in (0, height - 1) or x in (0, width - 1))
    while queue:
        i = queue.popleft()
        if not water[i] or out[i]:
            continue
        out[i] = 255
        y, x = divmod(i, width)
        queue.extend(j for j, ok in ((i - 1, x > 0), (i + 1, x < width - 1), (i - width, y > 0), (i + width, y < height - 1)) if ok)
    return out


class SeaMask(unittest.TestCase):
    def test_the_mask_is_the_walk_from_the_edge(self):
        rng = np.random.default_rng(3)
        for width, height, share in ((37, 23, 0.45), (64, 64, 0.6), (1, 9, 0.7), (50, 3, 0.5)):
            blue = np.where(rng.random(width * height) < share, sea.WATER + 5, 200).astype(np.uint8)
            classes = np.zeros((width * height, 4), np.uint8)
            classes[:, 2] = blue
            classes[:, 0] = rng.integers(0, 255, width * height)
            data = classes.tobytes()
            got = sea.sea_mask(data, width, height)
            self.assertEqual(bytes(got), bytes(walked(data, width, height)), (width, height))

    def test_a_lake_and_a_diagonal_touch_are_not_the_sea(self):
        width, height = 6, 6
        blue = np.zeros((height, width), np.uint8)
        blue[0, :] = 255
        blue[3, 3] = 255
        blue[1, 1] = 0
        blue[2, 2] = 255
        classes = np.zeros((height, width, 4), np.uint8)
        classes[:, :, 2] = blue
        got = np.frombuffer(bytes(sea.sea_mask(classes.tobytes(), width, height)), np.uint8).reshape(height, width)
        self.assertTrue((got[0] == 255).all())
        self.assertEqual(int(got[2, 2]) + int(got[3, 3]), 0)


if __name__ == "__main__":
    unittest.main()
