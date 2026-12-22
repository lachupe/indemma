import numpy as np

from bake.far import far_levels as fl


class Drawer:
    def __init__(self, most=None, driver="test driver", drew=None):
        self.calls = []
        self.most = most
        self.named = driver
        self.drew = driver if drew is None else drew

    def driver(self, folder):
        return self.named

    def __call__(self, files, todo):
        self.calls.append(list(todo))
        for key in todo[:self.most]:
            level = fl.LEVELS[key[0]]
            with open(files.cover(key), "rb") as handle:
                cover = handle.read()
            seed = int(fl.digest_of((packet(files.reads, key, cover), self.drew))[:16], 16)
            with open(files.drawn(key), "wb") as handle:
                handle.write(np.random.default_rng(seed).integers(0, 256, fl.drawn_bytes(level), np.uint8).tobytes())
        return self.drew, "" if self.most is None else "stopped after %d" % self.most


def packet(reads, key, cover=None):
    level = fl.LEVELS[key[0]]
    reach = fl.reaches(level, reads.grids)
    cuts = [(name, grid.cut(fl.footprint(level, key[1], key[2], reach[name])).copy()) for name, grid in sorted(reads.grids.items())]
    return fl.cover_pictures(reads.cover, key) if cover is None else cover, cuts, sorted(reads.ctx().items())
