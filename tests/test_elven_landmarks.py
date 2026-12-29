import json
import math
import os
import unittest

import numpy as np

from tools.house_lab import elven_landmarks, forts, part_mesh, rivendell_landmarks

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def loaded(*path):
    with open(os.path.join(ROOT, "data", *path), encoding="utf-8") as handle:
        return json.load(handle)


class ElvenLandmarks(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        places = loaded("house_kit", "forts.json")["places"]
        cls.drawn = [(space, spec) for space, spec in places.items() if any(shape["kind"] in elven_landmarks.KINDS for shape in spec["shapes"])]
        cls.plans = loaded("house_kit", "outer", "forts.json")["spaces"]

    def test_exact_piece_height_is_capped_without_enlarging_shorter_pieces(self):
        item = {"prop": "herbs:1", "pieces": ["large", "small", "uncapped"]}
        rules = {"herbs": {"pieces": [{"tallest": 0.6}, {"tallest": 0.6}, {}]}}
        models = {"large": {"height": 2, "drawn": 1.5}, "small": {"height": 0.4}, "uncapped": {"height": 2}}
        self.assertEqual(rivendell_landmarks.exact_item_piece_scales(item, rules, models), [0.3, 1.0, 1.0])

    def test_each_model_is_what_the_places_say(self):
        for shape in elven_landmarks.shapes():
            with open(elven_landmarks.FOLDER / f"{shape['file']}.glb", "rb") as handle:
                self.assertEqual(handle.read(), elven_landmarks.made(shape), shape["file"])

    def test_no_face_is_turned_away(self):
        for shape in elven_landmarks.shapes():
            self.assertEqual(part_mesh.turned_away(forts.mesh_of(shape["file"])), 0, shape["file"])

    def test_a_leaf_hangs_only_where_the_shape_has_one(self):
        for space, spec in self.drawn:
            hung = sum(row["part"] == "door_leaf" for row in self.plans[space]["placements"])
            self.assertEqual(hung, sum(bool(shape.get("door", {}).get("leaf")) for shape in spec["shapes"]), space)

    def test_each_model_stood_in_a_plan_is_one_of_ours(self):
        known = json.dumps(loaded("props", "imported_pieces.json"))
        for space, spec in self.drawn:
            props = [prop for shape in spec["shapes"] for prop in shape.get("props", [])]
            self.assertEqual(self.plans[space].get("props", []), props, space)
            for prop in props:
                self.assertIn(os.path.splitext(os.path.basename(prop["model"]))[0], known, space)

    def test_a_pale_course_stone_stands_little_and_evenly_before_its_core(self):
        radius, step = 4.0, math.tau / elven_landmarks.SIDES
        mesh = elven_landmarks.Mesh("courses")
        mesh.courses(lambda _: radius, 0.0, 6.0, 0.6, 1.65, "body", (0.9, 1.0))
        points = np.array(mesh.held["body"]["points"])
        stand = []
        for triangle in mesh.held["body"]["triangles"]:
            middle = points[list(triangle)].mean(axis=0)
            normal = np.array(mesh.held["body"]["normals"])[list(triangle)].mean(axis=0)
            angle = math.atan2(middle[0], -middle[2])
            facet = (math.floor(angle / step) + 0.5) * step
            out = middle[0] * math.sin(facet) - middle[2] * math.cos(facet)
            if abs(normal[1]) < 0.1 and normal[0] * middle[0] + normal[2] * middle[2] > 0.9 * math.hypot(middle[0], middle[2]):
                stand.append(out - radius * math.cos(step / 2))
        self.assertGreater(len(stand), 100)
        self.assertGreater(min(stand), 0.008)
        self.assertLess(max(stand), 0.015)


if __name__ == "__main__":
    unittest.main()
