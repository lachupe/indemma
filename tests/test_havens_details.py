import json
import unittest

import numpy as np

from tests.havens_models import ROOT, glb, vertices
from tools.house_lab.rivendell_landmarks import model_stand_in_row


class HavensDetailsTest(unittest.TestCase):
    def test_installed_meshes_match_placements_and_loading_boxes(self):
        pieces = json.loads((ROOT / "data/props/imported_pieces.json").read_text())["pieces"]
        kit = json.loads((ROOT / "data/props/meshy_kits/havens-details.json").read_text())
        models = json.loads((ROOT / "data/render/model_stand_ins.json").read_text())["models"]
        rooms = json.loads((ROOT / "data/overlays/readings.json").read_text())["rooms"]
        used = {key for room in rooms.values() for line in room.get("hand", []) for key in line.get("pieces", [])}
        for number, item in kit["items"].items():
            key = item["piece"]
            with self.subTest(piece=key):
                self.assertIn(key, used)
                row = pieces[key]
                self.assertEqual((row["kit"], row["item"]), (kit["kit"], int(number)))
                path = ROOT / kit["dest"] / (item["name"] + ".glb")
                self.assertEqual(row["path"], "res://" + path.relative_to(ROOT).as_posix())
                points = vertices(row)
                self.assertAlmostEqual(float(points[:, 1].min()), 0, delta=0.001)
                np.testing.assert_allclose(np.ptp(points, axis=0), [row["width"], row["height"], row["depth"]], atol=0.001)
                self.assertEqual(models[row["path"]], model_stand_in_row(path, row["stand_in"]))

    def test_silk_and_rigging_show_both_faces_and_tree_leaves_cut_out(self):
        pieces = json.loads((ROOT / "data/props/imported_pieces.json").read_text())["pieces"]
        for key, row in pieces.items():
            if row.get("kit") != "havens-details":
                continue
            with self.subTest(piece=key):
                _, doc, _ = glb(row)
                surfaces = [part for mesh in doc["meshes"] for part in mesh["primitives"]]
                materials = [doc["materials"][part["material"]] for part in surfaces]
                self.assertTrue(materials)
                if key in {"harlond_cobweb_trellis", "havens_fishing_boat_masts"}:
                    self.assertTrue(all(m.get("doubleSided") for m in materials))
                if key.endswith("_tree"):
                    self.assertTrue(any(m.get("alphaMode") == "MASK" for m in materials))
                if any(any(m.get("emissiveFactor", [])) for m in materials):
                    self.assertTrue(row.get("keep_emission"))
