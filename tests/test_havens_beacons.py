import json
import unittest
from collections import Counter

import numpy as np

from bake.layout_py import overlay_check
from bake.props import decide
from tools.blender import glb_share_picture
from tools.house_lab import havens_beacons as beacons

ROOMS = {"harlond": "mm:1705", "forlond": "mume:7577966"}


def read(path):
    doc, data = glb_share_picture.read(path.read_bytes())

    def values(index):
        accessor = doc["accessors"][index]
        view = doc["bufferViews"][accessor["bufferView"]]
        components = {"VEC3": 3, "VEC4": 4, "SCALAR": 1}[accessor["type"]]
        dtype = "<u4" if accessor["componentType"] == 5125 else "<f4"
        return np.frombuffer(data, dtype, accessor["count"] * components, offset=view["byteOffset"]).reshape(-1, components)

    return [(doc["materials"][piece["material"]], values(piece["attributes"]["POSITION"]),
             values(piece["attributes"]["NORMAL"]), values(piece["indices"]).reshape(-1, 3))
            for piece in doc["meshes"][0]["primitives"]]


class HavensBeacons(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.readings = json.loads((beacons.ROOT / "data/overlays/readings.json").read_text())["rooms"]
        cls.pieces = json.loads((beacons.ROOT / "data/props/imported_pieces.json").read_text())["pieces"]

    def test_exact_hand_assembly_replaces_words_and_lights_the_room(self):
        for name, key in ROOMS.items():
            row = self.readings[key]
            self.assertEqual(overlay_check.patch_error(row), "")
            hand = row["hand"]
            lamps = [item for item in hand if decide.kind_of(item["prop"]) == "lamp"]
            self.assertEqual(len(lamps), 1)
            item = lamps[0]
            paths = item["pieces"]
            self.assertEqual(len(paths), 1)
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(item["anchor"], "floor")
            self.assertTrue(overlay_check.valid_lamp(row["lamp"]))
            self.assertEqual(row["lamp"]["kind"], "lamp")
            self.assertIn("lamp", decide.hand_rooms({"data/overlays/readings.json#rooms#" + key: row})[key]["suppress"])
            piece = self.pieces[paths[0]]
            self.assertTrue(piece["keep_emission"])
            self.assertNotIn("fire", piece)
            self.assertFalse(piece["centre"])
            self.assertAlmostEqual(item["height"], piece["height"], delta=.01)
            self.assertGreater(np.linalg.norm(item["at"]) - max(piece["width"], piece["depth"]) / 2, .35)
            self.assertEqual([piece["path"], *piece["lod"]], ["res://" + path.relative_to(beacons.ROOT).as_posix()
                                                               for path in beacons.targets(beacons.OUT, name)])

    def test_each_level_has_real_supported_crystal_and_distinct_solid_bodies(self):
        for name, material_name in (("harlond", "Havens Bronze"), ("forlond", "Havens Pale Marble")):
            previous = float("inf")
            for path in beacons.targets(beacons.OUT, name):
                surfaces = read(path)
                self.assertEqual(len(surfaces), 2)
                material, support, _, support_faces = surfaces[0]
                self.assertEqual(material["name"], material_name)
                self.assertNotIn("emissiveFactor", material)
                crystal, orb, _, _ = surfaces[1]
                self.assertEqual(crystal["name"], "Havens Radiant Crystal")
                self.assertGreater(min(crystal["emissiveFactor"]), .5)
                self.assertGreater(crystal["extensions"]["KHR_materials_emissive_strength"]["emissiveStrength"], 1.0)
                self.assertAlmostEqual(float(support[:, 1].min()), 0.0, delta=1e-5)
                self.assertGreater(float(orb[:, 1].min()), 1.0)
                self.assertGreater(float(support[:, 1].max()), float(orb[:, 1].min()))
                center = (orb.min(axis=0) + orb.max(axis=0)) / 2
                radius = float((orb[:, 1].max() - orb[:, 1].min()) / 2)
                distances = np.linalg.norm(support - center, axis=1)
                contacts = support[distances < radius + .025]
                if name == "harlond":
                    self.assertGreater(len(contacts), 0, "the orb touches its four arms")
                    for axis in (0, 2):
                        self.assertTrue((contacts[:, axis] < -.25).any())
                        self.assertTrue((contacts[:, axis] > .25).any())
                else:
                    top = float(support[:, 1].max())
                    faces = support[support_faces]
                    horizontal = faces[np.isclose(faces[:, :, 1], top).all(axis=1)]
                    triangles = horizontal[:, :, [0, 2]]
                    sides = np.roll(triangles, -1, axis=1) - triangles
                    toward = center[[0, 2]] - triangles
                    cross = sides[:, :, 0] * toward[:, :, 1] - sides[:, :, 1] * toward[:, :, 0]
                    self.assertTrue((np.all(cross >= -1e-5, axis=1) | np.all(cross <= 1e-5, axis=1)).any(),
                                    "the marble top supports the orb across its lowest point")
                    self.assertLess(top, center[1] - radius / 2)
                count = sum(len(surface[3]) for surface in surfaces)
                self.assertLess(count, previous)
                previous = count
                for _, points, normals, triangles in surfaces:
                    faces = points[triangles]
                    cross = np.cross(faces[:, 1] - faces[:, 0], faces[:, 2] - faces[:, 0])
                    self.assertTrue((np.linalg.norm(cross, axis=1) > 1e-8).all())
                    self.assertTrue((np.einsum("ij,ij->i", cross, normals[triangles].sum(axis=1)) > 0).all())
                    edges = Counter(tuple(sorted((tuple(np.round(a, 5)), tuple(np.round(b, 5)))))
                                    for face in faces for a, b in zip(face, np.roll(face, -1, axis=0), strict=True))
                    self.assertTrue(all(n == 2 for n in edges.values()), f"{path.name}: open surface")


if __name__ == "__main__":
    unittest.main()
