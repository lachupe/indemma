# guards: assets/wallkits/mannish/wall.glb assets/wallkits/mannish/wall-half.glb assets/wallkits/mannish/wall-buttress.glb assets/wallkits/mannish/wall-course.glb assets/wallkits/mannish/wall-half-course.glb assets/texture_variants/meshy/low/wallkits/mannish/wall.glb assets/texture_variants/meshy/low/wallkits/mannish/wall-half.glb assets/texture_variants/meshy/low/wallkits/mannish/wall-buttress.glb tools/meshy_kit/turn_blocks.py tools/meshy/solid_bands.py
import math
import os
import sys
import unittest

import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools", "meshy_kit"))

import split  # noqa: E402

KITS = "wallkits/mannish/"
LOW = "texture_variants/meshy/low/wallkits/mannish/"
PANELS = [KITS + n for n in ("wall", "wall-half", "wall-buttress", "wall-course", "wall-half-course")]
PANELS += [LOW + n for n in ("wall", "wall-half", "wall-buttress")]
ANGLES = range(-50, 51, 10)
HEIGHTS = (0.15, 0.4, 0.6, 0.85)
STEP = 0.05
EDGE = 0.05
STONE_TALL = 0.35
FLUSH = 0.001
COURSED = [KITS + n for n in ("wall", "wall-half", "wall-buttress")]
COURSED += [LOW + n for n in ("wall", "wall-half", "wall-buttress")]


def triangles(path):
    doc, _, accessor = split.read_glb(path)
    parts = []
    for primitive in doc["meshes"][0]["primitives"]:
        points = accessor(primitive["attributes"]["POSITION"]).astype(float)
        parts.append(points[accessor(primitive["indices"]).astype(int).reshape(-1, 3)])
    return np.concatenate(parts)


def met(corner, origin, way, culled):
    a, e1, e2 = corner[:, 0], corner[:, 1] - corner[:, 0], corner[:, 2] - corner[:, 0]
    p = np.cross(way[:, None, :], e2[None, :, :])
    det = np.einsum("tk,rtk->rt", e1, p)
    live = (det > 1e-12) if culled else (np.abs(det) > 1e-12)
    inverse = 1 / np.where(live, det, 1)
    offset = origin[:, None, :] - a[None, :, :]
    u = np.einsum("rtk,rtk->rt", offset, p) * inverse
    q = np.cross(offset, e1[None, :, :])
    v = np.einsum("rk,rtk->rt", way, q) * inverse
    t = np.einsum("tk,rtk->rt", e2, q) * inverse
    return (live & (u >= -1e-9) & (v >= -1e-9) & (u + v <= 1 + 1e-9) & (t > 0)).any(1)


def slits(path):
    corner = triangles(path)
    low, high = corner.reshape(-1, 3).min(0), corner.reshape(-1, 3).max(0)
    long, depth = 0, 2
    middle = (low + high) / 2
    found = set()
    for side in (1, -1):
        for angle in ANGLES:
            radian = math.radians(angle)
            way = np.array([math.sin(radian), 0.0, -math.cos(radian) * side])
            clear = high[2] - low[2]
            reach = (high[long] - low[long]) / 2 - clear * abs(math.tan(radian)) - EDGE
            xs = np.arange(-reach, reach + 1e-9, STEP)
            if len(xs) == 0:
                continue
            ys = low[1] + (high[1] - low[1]) * np.array(HEIGHTS)
            grid = np.array([[x, y] for x in xs for y in ys])
            origin = np.zeros((len(grid), 3))
            origin[:, long], origin[:, 1], origin[:, depth] = grid[:, 0], grid[:, 1], middle[depth]
            origin -= way * 10
            ways = np.tile(way, (len(grid), 1))
            gap = met(corner, origin, ways, False) & ~met(corner, origin, ways, True)
            for k, x in enumerate(xs):
                if gap[k * len(ys):(k + 1) * len(ys)].sum() >= 2:
                    found.add(round(float(x), 2))
    return sorted(found)


def bodies(corner):
    ids = np.unique(corner.reshape(-1, 3).round(4), axis=0, return_inverse=True)[1].reshape(-1, 3)
    parent = list(range(ids.max() + 1))

    def find(x):
        while parent[x] != x:
            parent[x] = parent[parent[x]]
            x = parent[x]
        return x
    for a, b, c in ids:
        parent[find(a)] = find(b)
        parent[find(b)] = find(c)
    label = np.array([find(t[0]) for t in ids])
    for one in np.unique(label):
        yield corner[label == one], ids[label == one]


def broken(path):
    corner = triangles(path)
    width = np.ptp(corner[:, :, 0])
    courses, faults = 0, []
    for body, ids in bodies(corner):
        if np.ptp(body[:, :, 1]) > STONE_TALL:
            continue
        courses += 1
        edges = np.sort(np.concatenate([ids[:, [0, 1]], ids[:, [1, 2]], ids[:, [2, 0]]]), axis=1)
        shut = (np.unique(edges, axis=0, return_counts=True)[1] == 2).all()
        if not shut or np.ptp(body[:, :, 0]) < width - FLUSH:
            faults.append((round(float(body[:, :, 1].min()), 2), round(float(body[:, :, 0].min()), 2)))
    return courses, sorted(faults)


class WallKitCulling(unittest.TestCase):
    def test_courses_are_one_closed_body_from_end_to_end(self):
        for name in COURSED:
            path = os.path.join(ROOT, "assets", name + ".glb")
            with self.subTest(panel=name):
                if not os.path.exists(path):
                    self.skipTest(name + " is not installed here")
                courses, faults = broken(path)
                self.assertTrue(courses, name + " has no stone course")
                self.assertEqual(len(faults), 0, "%s: %d of %d course bodies are open or stop short of the panel's ends, first at (y, x) %s" % (name, len(faults), courses, faults[:3]))

    def test_panels_are_shut_with_back_faces_culled(self):
        for name in PANELS:
            path = os.path.join(ROOT, "assets", name + ".glb")
            with self.subTest(panel=name):
                if not os.path.exists(path):
                    self.skipTest(name + " is not installed here")
                found = slits(path)
                self.assertEqual(found, [], "%s shows a slit when back faces are culled, at x %s..%s" % (name, found[:1], found[-1:]))


if __name__ == "__main__":
    unittest.main()
