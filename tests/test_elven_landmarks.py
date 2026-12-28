import json
import os
import unittest

from tools.house_lab import elven_landmarks, forts, part_mesh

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


if __name__ == "__main__":
    unittest.main()
