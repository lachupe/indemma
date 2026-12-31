import unittest

import numpy as np

from bake.cave_shell import mesh
from tests import test_cave_openings as made


class Probe(unittest.TestCase):
    def test_probe(self):
        made.Hall.setUpClass()
        f, parts = made.Hall.f, made.Hall.parts
        holes, _ = mesh.loose_edges(f, parts)
        print("PROBE parts", [(n, len(p[0]), len(p[-1])) for n, p in parts.items()])
        edges = []
        for name in mesh.HOLLOW:
            if name not in parts:
                continue
            v, tri = parts[name][0], np.asarray(parts[name][-1]).reshape(-1, 3)
            for t in tri:
                for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])):
                    edges.append((name, v[a], v[b], v[t].mean(axis=0)))
        mids = np.array([(e[1] + e[2]) / 2 for e in edges])
        allv = [(n, p[0]) for n, p in parts.items()]
        for h in holes[:: len(holes) // 24]:
            near = np.flatnonzero(np.linalg.norm(mids - h, axis=1) < 0.02)
            print("PROBE hole", np.round(h, 3).tolist(), "uses", len(near))
            for i in near[:3]:
                name, a, b, c = edges[i]
                print("PROBE   ", name, np.round(a, 3).tolist(), np.round(b, 3).tolist(), "tri centre", np.round(c, 3).tolist())
                for end in (a, b):
                    got = []
                    for n, v in allv:
                        d = np.linalg.norm(v - end, axis=1)
                        got += [(n, np.round(v[k], 3).tolist()) for k in np.flatnonzero(d < 1.2)[:40] if d[k] > 0.001]
                    got.sort(key=lambda g: np.linalg.norm(np.array(g[1]) - end))
                    same = [n for n, v in allv if (np.linalg.norm(v - end, axis=1) <= 0.001).any()]
                    print("PROBE     end", np.round(end, 3).tolist(), "same point in", same, "next", got[:4])
