import json
import unittest

import numpy as np

from bake.edges import kit_face, way_sides
from tools.house_lab import alkarambar, alkarambar_parts, part_mesh


class Alkarambar(unittest.TestCase):
    def test_crown_replaces_the_narrow_gate_and_fits_the_carved_pair(self):
        plan = alkarambar.plan()
        edge = {"kind": "drawn", "portal": {"space": alkarambar.SPACE},
                "doorway": kit_face.in_stated_kit("rivendell_wall")}
        kit_face.framed(edge)
        self.assertFalse(edge["doorway"]["file"])
        opening = way_sides.opening_of(edge)
        leaf, _ = way_sides.fitted(None, {"kind": "plank"}, opening, {"leaf": "plank"}, edge, {"leaf": "plank"})
        self.assertEqual(leaf, {"kind": plan["leaf_kind"], "opening": plan["opening"]})
        door, = [r for r in plan["placements"] if r["part"] == "door_leaf"]
        width, height, depth = door["size"]
        self.assertEqual((width, height), (opening["width"], opening["height"]))
        self.assertAlmostEqual(door["origin"][0] - door["pivot"][0], width / 2)
        table = json.loads(alkarambar.LOOKS.with_name("parts.json").read_bytes())
        slot = table["pieces"]["door_leaf_marble"]
        self.assertEqual(door["key"].split("/")[-1], slot["tail"])
        self.assertEqual(len(slot["files"]), 2)
        for file in slot["files"]:
            low, high = part_mesh.bounds(part_mesh.read(alkarambar_parts.OUT.parent / (file + ".glb")))
            np.testing.assert_allclose(high - low, [width / 2, height, depth])
            np.testing.assert_allclose(high, -low)

    def test_portico_and_jambs_leave_the_walkway_clear(self):
        plan = alkarambar.plan()
        half = plan["opening"]["width"] / 2
        for row in plan["placements"]:
            if row["part"] == "door_leaf":
                continue
            x, y, z = row["origin"]
            w, h, d = row["size"]
            if z + d / 2 < -0.4 or y + h / 2 <= 0 or y - h / 2 >= 3:
                continue
            self.assertGreaterEqual(abs(x) - w / 2 + 1e-6, half, row["key"])

    def test_sanctuary_and_hall_details_are_closed_and_grounded(self):
        for name in ("column", "pedestal", "inscription", "lancet"):
            mesh = part_mesh.read(alkarambar_parts.OUT / (name + ".glb"))
            self.assertFalse(list(part_mesh.edges_left(mesh)), name)
            self.assertAlmostEqual(part_mesh.bounds(mesh)[0][1], 0, msg=name)
