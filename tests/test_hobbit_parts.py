from __future__ import annotations

import json
import tempfile
import unittest
from pathlib import Path

import numpy as np

from tools.house_lab import hobbit_parts, hobbit_view, part_mesh

ROOT = Path(__file__).resolve().parents[1]
TABLE = json.loads(hobbit_parts.TABLE.read_text(encoding="utf-8"))
MATERIALS = json.loads((ROOT / "data" / "house_kit" / "materials.json").read_text(encoding="utf-8"))["materials"]
CAPS = {"window": 950, "door": 900, "leaf-round": 700, "leaf-carved": 3050, "walls": 4000, "roof": 5500, "far": 1400, "steps": 400, "chimney": 500}


def cap_of(name):
    return next(cap for word, cap in CAPS.items() if name.startswith(word) or f"-{word}" in name)


class HobbitParts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.meshes = {path.stem: part_mesh.read(path) for path in sorted(hobbit_parts.FOLDER.glob("*.glb"))}

    def test_every_part_is_closed_turned_outward_and_within_its_cap(self):
        self.assertTrue(self.meshes)
        for name, mesh in self.meshes.items():
            self.assertLessEqual({each["surface"] for each in mesh}, set(hobbit_parts.SURFACES), name)
            self.assertEqual(part_mesh.turned_away(mesh), 0, name)
            self.assertLessEqual(part_mesh.triangles(mesh), cap_of(name), name)
            for each in mesh:
                self.assertTrue(np.allclose(np.linalg.norm(each["normals"], axis=1), 1.0, atol=1e-3), name)
        for name, solids in hobbit_parts.parts(TABLE).items():
            for solid in solids:
                solid.settled()

    def test_the_files_are_what_the_table_makes(self):
        made = hobbit_parts.parts(TABLE)
        self.assertEqual(set(made), set(self.meshes))
        for name, solids in made.items():
            with tempfile.NamedTemporaryFile(suffix=".glb") as handle:
                handle.write(hobbit_parts.glb(name, solids))
                handle.flush()
                again = part_mesh.read(Path(handle.name))
            for one, two in zip(self.meshes[name], again, strict=True):
                self.assertEqual(len(one["triangles"]), len(two["triangles"]), name)
                self.assertTrue(np.allclose(one["vertices"], two["vertices"], atol=1e-3), name)

    def test_a_part_far_away_is_a_tenth_of_the_house_and_as_large(self):
        for house in TABLE["houses"]:
            rows = hobbit_view.house(TABLE, house)
            near = sum(part_mesh.triangles(self.meshes[row["file"].split("/")[-1]]) for row in rows if 1 in row["levels"])
            middle = sum(sum(part_mesh.bold([each]) for each in self.meshes[row["file"].split("/")[-1]]) for row in rows if 2 in row["levels"])
            far = part_mesh.triangles(self.meshes[house + "-far"])
            self.assertLess(middle, near * 0.8, house)
            self.assertLess(far, near * 0.13, house)
            boxes = [np.array(part_mesh.bounds(self.meshes[row["file"].split("/")[-1]])) + row["at"] for row in rows if 1 in row["levels"] and any(word in row["file"] for word in ("-walls", "-roof", "-chimney"))]
            low, high = np.min(boxes, axis=(0, 1)), np.max(boxes, axis=(0, 1))
            far_low, far_high = part_mesh.bounds(self.meshes[house + "-far"])
            self.assertTrue(np.allclose(high - low, far_high - far_low, atol=0.6), house)

    def test_every_look_is_a_material_the_kit_has(self):
        for look in TABLE["looks"].values():
            for material, _ in look.values():
                self.assertTrue(material == "turf" or material in MATERIALS, material)

    def test_every_doorway_holds_its_door_and_stands_in_a_wall(self):
        for house in TABLE["houses"]:
            rows = {(row["file"].split("/")[-1], tuple(row["at"])) for row in hobbit_view.house(TABLE, house)}
            for name, at in rows:
                if name.startswith("door"):
                    self.assertIn((name.replace("door", "leaf"), at), rows, house)
            self.assertTrue(any(name.startswith("door") for name, _ in rows), house)

    def test_straw_lies_down_the_slope_without_a_smear(self):
        for mesh in (each for name, held in self.meshes.items() if name.endswith("-roof") for each in held if {"trim"} & {other["surface"] for other in held} and each["surface"] == "body"):
            corners, coords = mesh["vertices"][mesh["triangles"]], mesh["coords"][mesh["triangles"]]
            flat = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
            area = np.linalg.norm(flat, axis=1)
            seen = (area > 0.1) & (flat[:, 1] > 0.2 * area)
            one, two = coords[seen][:, 1] - coords[seen][:, 0], coords[seen][:, 2] - coords[seen][:, 0]
            share = np.abs(one[:, 0] * two[:, 1] - one[:, 1] * two[:, 0]) / area[seen]
            self.assertGreater(share.min(), 0.25)
            self.assertLess(share.max(), 5.0)

    def test_the_knob_is_in_the_middle_of_the_door(self):
        for name in ("leaf-round", "leaf-carved"):
            knob = next(each for each in self.meshes[name] if each["surface"] == "accent")
            low, high = part_mesh.bounds([knob])
            self.assertTrue(np.allclose((low + high)[:2] / 2, 0.0, atol=0.01), name)
            self.assertGreater(high[2], max(part_mesh.bounds([each])[1][2] for each in self.meshes[name] if each["surface"] != "accent"), name)

    def test_a_house_floor_and_its_openings_fit_the_wall(self):
        for house, spec in TABLE["houses"].items():
            for block in spec.get("blocks", []):
                for side in hobbit_parts.SIDES:
                    reach = block["half"][0 if side in ("front", "back") else 1] - block["corner"]
                    spans = sorted((at - TABLE["openings"][name]["half"], at + TABLE["openings"][name]["half"]) for name, at, _ in block.get(side, []))
                    for low, high in spans:
                        self.assertLessEqual(max(-low, high) + hobbit_parts.MARGIN, reach, (house, side))
                    for (_, end), (start, _) in zip(spans, spans[1:], strict=False):
                        self.assertGreater(start - end, 2 * hobbit_parts.MARGIN, (house, side))


if __name__ == "__main__":
    unittest.main()
