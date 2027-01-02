from __future__ import annotations

import json
import tempfile
import unittest
from itertools import pairwise
from pathlib import Path

import numpy as np

from tools.house_lab import hobbit_parts, hobbit_view, part_mesh

ROOT = Path(__file__).resolve().parents[1]
TABLE = json.loads(hobbit_parts.TABLE.read_text(encoding="utf-8"))
MATERIALS = json.loads((ROOT / "data" / "house_kit" / "materials.json").read_text(encoding="utf-8"))["materials"]
WHOLE, SHARES = 19000, {"near": 1.0, "middle": 0.5, "far": 0.17}


class HobbitParts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.meshes = {path.stem: part_mesh.read(path) for path in sorted(hobbit_parts.FOLDER.glob("*.glb"))}

    def test_every_part_is_closed_and_turned_outward(self):
        self.assertTrue(self.meshes)
        for name, mesh in self.meshes.items():
            self.assertLessEqual({each["surface"] for each in mesh}, set(hobbit_parts.SURFACES), name)
            self.assertEqual(part_mesh.turned_away(mesh), 0, name)
            for each in mesh:
                self.assertTrue(np.allclose(np.linalg.norm(each["normals"], axis=1), 1.0, atol=1e-3), name)
        for solids in hobbit_parts.parts(TABLE).values():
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

    def level(self, house, level):
        return [each for name in ("walls", "roof") for each in self.meshes[f"{house}-{name}-{level}"]]

    def test_a_house_is_light_enough_and_as_large_at_every_level(self):
        for house in TABLE["houses"]:
            near = part_mesh.triangles(self.level(house, "near"))
            self.assertLessEqual(near + part_mesh.triangles(self.meshes[house + "-leaf"]) + part_mesh.triangles(self.meshes[house + "-glass"]), WHOLE, house)
            low, high = part_mesh.bounds(self.level(house, "near"))
            for level, share in SHARES.items():
                self.assertLessEqual(part_mesh.triangles(self.level(house, level)), near * share, (house, level))
                own = part_mesh.bounds(self.level(house, level))
                self.assertTrue(np.allclose(own, (low, high), atol=0.75), (house, level))

    def test_every_house_fits_the_height_of_a_room_and_its_roof(self):
        for house in TABLE["houses"]:
            self.assertLessEqual(part_mesh.bounds(self.level(house, "near"))[1][1], 8.35, house)

    def test_every_look_is_a_material_the_kit_has(self):
        for look in TABLE["looks"].values():
            for material, _ in look.values():
                self.assertTrue(material == "turf" or material in MATERIALS, material)

    def test_every_doorway_holds_its_door_and_stands_in_a_wall(self):
        for house, spec in TABLE["houses"].items():
            doors = [(at[0], at[1] + TABLE["openings"][name]["high"] / 2, at[2]) for name, at, _ in hobbit_parts.openings_of(spec) if name.startswith("door")]
            leaves = [tuple(row["at"]) for row in hobbit_view.house(TABLE, house) if row["file"].endswith("-leaf")]
            self.assertEqual(len(doors), 1, house)
            self.assertEqual(doors, leaves, house)

    def test_straw_lies_down_the_slope_without_a_smear(self):
        for mesh in (each for name, held in self.meshes.items() if name.endswith("-roof-near") and "trim" in {other["surface"] for other in held} for each in held if each["surface"] == "body"):
            corners, coords = mesh["vertices"][mesh["triangles"]], mesh["coords"][mesh["triangles"]]
            flat = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
            area = np.linalg.norm(flat, axis=1)
            seen = (area > 0.1) & (flat[:, 1] > 0.2 * area)
            one, two = coords[seen][:, 1] - coords[seen][:, 0], coords[seen][:, 2] - coords[seen][:, 0]
            share = np.abs(one[:, 0] * two[:, 1] - one[:, 1] * two[:, 0]) / area[seen]
            self.assertGreater(share.min(), 0.25)
            self.assertLess(share.max(), 5.0)

    def test_thatch_keeps_its_courses_and_their_dark_lines_at_the_middle_level(self):
        for house, spec in TABLE["houses"].items():
            if TABLE["looks"][spec["look"]]["roof"][0] == "turf":
                continue
            for block in spec["blocks"]:
                near, middle = (hobbit_parts.loaf(block, TABLE["openings"], False, level) for level in ("near", "middle"))
                tones = [[np.mean([made.tones[v] for v in ring]) for ring in made.over] for made in (near, middle)]
                self.assertEqual(len(near.over), len(middle.over), house)
                self.assertTrue(np.allclose(*tones, atol=0.03), house)

    def test_thatch_keeps_its_comb_at_every_level(self):
        for house, spec in TABLE["houses"].items():
            combed = [any(each["surface"] == "trim" for each in self.meshes[f"{house}-roof-{level}"]) for level in SHARES]
            self.assertEqual(combed, [TABLE["looks"][spec["look"]]["roof"][0] != "turf"] * len(combed), house)

    def test_a_door_has_its_metal_apart_and_its_knob_in_the_middle(self):
        for house in TABLE["houses"]:
            leaf = {each["surface"]: each for each in self.meshes[house + "-leaf"]}
            self.assertEqual(set(leaf), {"body", "accent"} if house == "great-house" else {"body", "trim", "accent"}, house)
            self.assertTrue(np.allclose(leaf["accent"]["vertices"][:, :2].mean(axis=0), 0.0, atol=0.01), house)
            self.assertLess(np.abs(leaf["accent"]["vertices"][:, :2]).max(), 0.11, house)
            tops = {surface: each["vertices"][:, 2].max() for surface, each in leaf.items()}
            self.assertEqual(max(tops, key=tops.get), "accent", house)

    def test_a_house_floor_and_its_openings_fit_the_wall(self):
        for house, spec in TABLE["houses"].items():
            for block in spec.get("blocks", []):
                for side in hobbit_parts.SIDES:
                    reach = block["half"][0 if side in ("front", "back") else 1] - block["corner"]
                    spans = sorted((at - TABLE["openings"][name]["half"], at + TABLE["openings"][name]["half"]) for name, at, _ in block.get(side, []))
                    for low, high in spans:
                        self.assertLessEqual(max(-low, high) + hobbit_parts.MARGIN, reach, (house, side))
                    for (_, end), (start, _) in pairwise(spans):
                        self.assertGreater(start - end, 2 * hobbit_parts.MARGIN, (house, side))


if __name__ == "__main__":
    unittest.main()
