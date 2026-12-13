import numpy as np

from bake.far import far_levels as fl


class Drawer:
    def __init__(self, most=None, driver="test driver", drew=None):
        self.calls = []
        self.most = most
        self.named = driver
        self.drew = driver if drew is None else drew

    def driver(self):
        return self.named

    def __call__(self, field, todo):
        self.calls.append(list(todo))
        out = {}
        for key in todo[:self.most]:
            level = fl.LEVELS[key[0]]
            seed = int(fl.digest_of((packet(field.reads, key, field), self.drew))[:16], 16)
            out[key] = np.random.default_rng(seed).integers(0, 256, fl.drawn_bytes(level), np.uint8).tobytes()
        return out, self.drew, "" if self.most is None else "stopped after %d" % self.most


def packet(reads, key, field=None):
    level = fl.LEVELS[key[0]]
    reach = fl.reaches(level, reads.grids)
    cuts = [(name, grid.cut(fl.footprint(level, key[1], key[2], reach[name])).copy()) for name, grid in sorted(reads.grids.items())]
    return (field or fl.Field(reads))(key), cuts, sorted(reads.ctx().items())
