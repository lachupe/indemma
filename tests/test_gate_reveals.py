"""The inside of every gate's way is closed: a ray from the middle of the opening, to either side or up, meets a face turned to it first."""

from __future__ import annotations

import json
import unittest
from pathlib import Path

import numpy as np

from tools.doorway_openings import reader

ROOT = Path(__file__).resolve().parent.parent
HEIGHTS = (0.15, 0.4, 0.6)
ACROSS = (-0.3, 0.02, 0.3)
THROUGH = (-0.3, 0.01, 0.3)

OPEN = {}


def gate_files():
    found = set()
    table = json.loads((ROOT / "data" / "props" / "wall_kits.json").read_text())

    def walk(value, keys):
        if isinstance(value, dict):
            for key, child in value.items():
                walk(child, (*keys, key))
        elif isinstance(value, list):
            for child in value:
                walk(child, keys)
        elif isinstance(value, str) and "house_parts/" in value and any("gate" in k or k == "stepped_heads" for k in keys if k not in table["kits"]) and not any("leaves" in k for k in keys):
            found.add(value.split("house_parts/")[1])

    walk(table, ())
    return sorted(found)


def surfaces(path):
    doc, accessor, local = reader(path)
    faces, both = [], []
    stack = [(i, np.eye(4)) for i in doc["scenes"][doc.get("scene", 0)]["nodes"]]
    while stack:
        i, parent = stack.pop()
        node = doc["nodes"][i]
        world = parent @ local(node)
        for prim in doc["meshes"][node["mesh"]]["primitives"] if "mesh" in node else ():
            points = accessor(prim["attributes"]["POSITION"], 3).astype(float)
            points = (np.c_[points, np.ones(len(points))] @ world.T)[:, :3]
            index = accessor(prim["indices"], 1).ravel()
            found = points[index.reshape(-1, 3)]
            faces.append(found)
            both.append(np.full(len(found), bool(doc["materials"][prim["material"]].get("doubleSided")) if "material" in prim else False))
        stack.extend((c, world) for c in node.get("children", []))
    return np.concatenate(faces), np.concatenate(both)


def seen(faces, both, origin, way):
    first, one, two = faces[:, 0], faces[:, 1] - faces[:, 0], faces[:, 2] - faces[:, 0]
    cross = np.cross(way, two)
    det = (one * cross).sum(1)
    live = np.abs(det) > 1e-10
    scale = np.where(live, det, 1.0)
    from_first = origin - first
    u = (from_first * cross).sum(1) / scale
    turned = np.cross(from_first, one)
    v = turned @ way / scale
    far = (two * turned).sum(1) / scale
    hit = live & (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6) & (far > 1e-4)
    if not hit.any():
        return "nothing"
    near = hit & (far <= far[hit].min() + 1e-3)
    return "" if ((det > 0) | both)[near].any() else "a back"


def holes(name, opening):
    faces, both = surfaces(ROOT / "assets" / "house_parts" / (name + ".glb"))
    wide, high, deep = opening["width"], opening["height"], opening["depth"]
    rays = [((0.013, high * y, deep * z), (side, 0.0, 0.0)) for y in HEIGHTS for z in THROUGH for side in (-1.0, 1.0)]
    rays += [((wide * x, high * 0.5, deep * z), (0.0, 1.0, 0.0)) for x in ACROSS for z in THROUGH]
    return [(origin, way, what) for origin, way in rays if (what := seen(faces, both, np.array(origin), np.array(way)))]


class GateReveals(unittest.TestCase):
    def test_no_gate_shows_the_inside_of_its_wall(self):
        openings = json.loads((ROOT / "data" / "doorway_openings.json").read_text())["openings"]
        failed = {}
        for name in gate_files():
            found = holes(name, openings["house_parts/" + name])
            if found:
                failed[name] = len(found)
        self.assertEqual(failed, OPEN)


if __name__ == "__main__":
    unittest.main()
