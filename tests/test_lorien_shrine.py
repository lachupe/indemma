from __future__ import annotations

import json
import math
import re
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT)]

from tools.house_lab import lorien_parts, lorien_shrine, part_mesh  # noqa: E402

FOLDER = ROOT / "assets/house_parts/lorien"
STAND_CLEAR = (ROOT / "src/runtime/rooms/stand_clear.gd").read_text(encoding="utf-8")
BODY, LOW, HIGH, UNDER = (float(re.search(r"const %s: float = ([0-9.]+)" % name, STAND_CLEAR).group(1)) for name in ("BODY", "LOW", "HIGH", "UNDER"))


def box_of(name, degrees=0.0):
    """The box the game keeps a body out of for one stood part: its own box, turned as the room turns it."""
    low, high = part_mesh.bounds(part_mesh.read(FOLDER / (name + ".glb")))
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    corners = [(x * c - z * s, x * s + z * c) for x in (low[0], high[0]) for z in (low[2], high[2])]
    xs, zs = zip(*corners, strict=True)
    return (min(xs), low[1], min(zs)), (max(xs), high[1], max(zs))


def is_free(boxes, x, z):
    for low, high in boxes:
        if low[1] > HIGH or high[1] < LOW or low[1] < -UNDER:
            continue
        if low[0] - BODY < x < high[0] + BODY and low[2] - BODY < z < high[2] + BODY:
            return False
    return True


class LorienShrineTest(unittest.TestCase):
    def test_every_part_a_room_stands_is_modelled_and_shipped(self):
        aloft = json.loads((ROOT / "data/props/aloft_tree.json").read_text(encoding="utf-8"))
        named = set(aloft["tree_rings"].values())
        for row in aloft["ground_stands"].values():
            named |= set(row["stands"]) | set(row.get("turned", {}))
        for stands in aloft["kept_stands"].values():
            named |= set(stands)
        for name in sorted(named):
            self.assertIn(name, {**lorien_parts.PARTS, **lorien_shrine.PARTS})
            self.assertTrue((FOLDER / (name + ".glb")).is_file(), name)

    def test_a_body_walks_into_the_shrine_from_the_east_and_stands_inside(self):
        row = json.loads((ROOT / "data/props/aloft_tree.json").read_text(encoding="utf-8"))["ground_stands"]["mume:925688"]
        boxes = [box_of(name) for name in row["stands"]]
        boxes += [box_of(name, degrees) for name, angles in row["turned"].items() for degrees in angles]
        for step in range(3, 19):
            self.assertTrue(is_free(boxes, step * 0.5, 0.0), "the east way at %s" % (step * 0.5))
        for eighth in range(8):
            for radius in (0.0, 2.0, 4.0):
                turn = math.radians(eighth * 45.0)
                self.assertTrue(is_free(boxes, radius * math.cos(turn), radius * math.sin(turn)), "inside at %s, %s out" % (eighth * 45, radius))
        for degrees in row["turned"]["shrine-column"]:
            turn = math.radians(degrees)
            self.assertFalse(is_free(boxes, lorien_shrine.CIRCLE * math.cos(turn), lorien_shrine.CIRCLE * math.sin(turn)), "the column at %s" % degrees)
        for degrees in row["turned"]["shrine-rail"]:
            turn = math.radians(degrees)
            self.assertFalse(is_free(boxes, 6.1 * math.cos(turn), 6.1 * math.sin(turn)), "the rail at %s" % degrees)

    def test_the_shipped_parts_are_what_the_script_models(self):
        with tempfile.TemporaryDirectory() as out, mock.patch.object(sys, "argv", ["lorien_shrine", "--out", out]), mock.patch("builtins.print"):
            lorien_shrine.main()
            for name in lorien_shrine.PARTS:
                made = (Path(out) / (name + ".glb")).read_bytes()
                self.assertEqual(made, (FOLDER / (name + ".glb")).read_bytes(), name)


if __name__ == "__main__":
    unittest.main()
