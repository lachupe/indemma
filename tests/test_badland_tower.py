import json
import unittest

import numpy as np

from bake.edges import way_sides
from bake.shared import outer_crowns
from tests.test_forts import struck
from tools.house_lab import badland_tower, forts, part_mesh


class Watchtowers(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.places = json.loads(forts.PLACES.read_text(encoding="utf-8"))["places"]
        cls.plans = json.loads(forts.OUT.read_text(encoding="utf-8"))["spaces"]

    def test_authored_tower_door_is_the_model_leaf_on_either_edge_order(self):
        for space, place in self.places.items():
            for shape in place["shapes"]:
                if shape["kind"] not in ("badland_tower", "dark_tower"):
                    continue
                with self.subTest(space=space):
                    room, side = shape["door"]["way"]
                    plan = self.plans[space]
                    self.assertNotIn("way", plan)
                    panel, = [p for p in plan["placements"] if p["part"] == "door_leaf"]
                    self.assertEqual(outer_crowns.own_leaf(space, room, side), panel)
                    self.assertEqual(outer_crowns.door_along(space, room, side), panel["origin"][0])
                    for face in ("a", "b"):
                        model, _ = way_sides.model_of(None, {face: room, "dir_" + face: side}, {"space": space})
                        self.assertEqual(model, "model:" + space)

    def test_leant_tower_models_are_current_closed_and_outward(self):
        for name, body in badland_tower.models():
            with self.subTest(name=name):
                self.assertEqual((forts.FOLDER / f"{name}.glb").read_bytes(), body.glb(name))
                surfaces = forts.mesh_of(name)
                self.assertEqual(part_mesh.open_edges(surfaces), 0)
                self.assertEqual(part_mesh.turned_away(surfaces), 0)
                if name.endswith("-door"):
                    self.assertFalse(part_mesh.slits(surfaces, 0.01))
                    self.assertLessEqual(part_mesh.triangles(surfaces), 300)

    def test_vines_wear_dark_wood_and_dull_green_leaves(self):
        kit = json.loads((forts.PLACES.parent / "parts.json").read_text(encoding="utf-8"))["pieces"]
        kinds = json.loads((forts.PLACES.parent / "materials.json").read_text(encoding="utf-8"))["materials"]
        finish = kit["fort_badland_tower"]["surfaces"]["accent"]
        self.assertIn("layer", kinds[finish["material"]])
        base = np.array([int(finish["colour"][i:i + 2], 16) / 255 for i in (0, 2, 4)]) ** 2.2
        plants, = [each for each in forts.mesh_of("badland-tower") if each["surface"] == "accent"]
        seen = (plants["tones"][:, :3] * base) ** (1 / 2.2)
        self.assertLess(seen.max(), 0.5)
        green = seen[:, 1] > seen[:, 0]
        self.assertTrue(0.2 < green.mean() < 0.9)
        self.assertLess(seen[~green].max(), 0.36)

    def test_stair_reaches_the_leaf_and_no_stone_blocks_the_door_or_slit(self):
        for space, spec in self.places.items():
            for shape in spec["shapes"]:
                if shape["kind"] != "badland_tower":
                    continue
                plan = self.plans[space]
                panel, = [row for row in plan["placements"] if row["part"] == "door_leaf"]
                self.assertEqual(plan["leaf_kind"], "slab")
                width, height, _ = panel["size"]
                _, middle, hung = panel["origin"]
                sill = middle - height / 2
                self.assertAlmostEqual(sill, shape["door"]["y"])
                low, high = part_mesh.bounds(forts.mesh_of(panel["file"].split("/")[-1]))
                np.testing.assert_allclose((high - low)[:2], [width, height], atol=0.001)
                for lod in (0.0, 0.9):
                    mesh = part_mesh.within(forts.mesh_of(shape["file"]), lod - 0.001, 1.0)
                    corners = np.concatenate([s["vertices"][s["triangles"]] for s in mesh])
                    reach = plan["door_foot"][2], hung
                    for x in np.linspace(-width / 2 + 0.03, width / 2 - 0.03, 7):
                        for y in np.linspace(sill + 0.03, sill + height - 0.03, 7):
                            self.assertFalse(struck(corners, 2, reach, x, y), (x, y))
                    for sign in (-1, 1):
                        self.assertTrue(struck(corners, 2, reach, sign * (width / 2 + 0.05), middle))
                    stairs = corners[:, :, [0, 2, 1]]
                    for i in range(shape["steps"]):
                        z = reach[0] + shape["tread"] * (i + 0.5)
                        y = (i + 1) * sill / shape["steps"]
                        self.assertTrue(struck(stairs, 2, (y - 0.01, y + 0.01), 0.08, z))
                        self.assertFalse(struck(stairs, 2, (y + 0.01, sill + height), 0.08, z))
                    slit = shape["slit"]
                    y = slit["sill"] + slit["tall"] / 2
                    head = sill + height
                    x = shape["lean"] * (y - head) / (shape["deck"] - head)
                    self.assertFalse(struck(corners, 2, reach, x, y))
                    self.assertTrue(struck(corners, 2, reach, x + slit["wide"], y))
