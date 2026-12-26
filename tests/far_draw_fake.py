import os
import time
import zlib

import numpy as np

from bake.far import far_levels as fl
from bake.far import land_drawn


def given_to(feed, row, seconds=60.0):
    end = time.monotonic() + seconds
    feed.give()
    while not os.path.exists(feed.cover(row)):
        if time.monotonic() > end:
            raise TimeoutError("no input for %s" % row.name)
        time.sleep(0.01)
        feed.give()


class Drawer:
    def __init__(self, most=None, driver="test driver", drew=None):
        self.calls = []
        self.most = most
        self.named = driver
        self.drew = driver if drew is None else drew
        self.reads = None

    def driver(self, folder):
        return self.named

    def picture(self, row, given):
        look = packet(self.reads, row.key, given) if isinstance(row.key, tuple) else (row.key, given)
        seed = int(fl.digest_of((look, self.drew))[:16], 16)
        rng = np.random.default_rng(seed)
        if "reduces" not in row.spec:
            return rng.integers(0, 256, row.size, np.uint8).tobytes()
        pictures = []
        for step in row.spec["reduces"]:
            one = rng.integers(0, 256, tuple(step["shape"]) + (4,), np.uint8)
            if step["name"].startswith("words"):
                one[..., :] = np.where(np.isin(step["ids"], sorted(land_drawn.MATERIALS)), one, 0)
            pictures.append(one.tobytes())
        return b"".join(pictures)

    def __call__(self, feed):
        self.calls.append([row.key for row in feed.rows])
        for at, row in enumerate(feed.rows[:self.most]):
            given_to(feed, row)
            given = zlib.decompress(fl.scratch_bytes(feed.cover(row)))
            fl.publish(feed.drawn(row), self.picture(row, given))
            if at % fl.AHEAD == fl.AHEAD - 1 and self.drew == feed.driver:
                feed.take()
        return self.drew, "" if self.most is None else "stopped after %d" % self.most


def built(reads, draw, **options):
    if isinstance(draw, Drawer) or hasattr(draw, "drawer"):
        getattr(draw, "drawer", draw).reads = reads
    return fl.build(reads, draw, **options)


def packet(reads, key, cover=None):
    level = fl.LEVELS[key[0]]
    reach = fl.reaches(level, reads.grids)
    cuts = [(name, grid.cut(fl.footprint(level, key[1], key[2], reach[name])).copy()) for name, grid in sorted(reads.grids.items())]
    return fl.cover_pictures(reads.cover, key) if cover is None else cover, cuts, sorted(reads.ctx().items())
