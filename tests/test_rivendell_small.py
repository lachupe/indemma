from __future__ import annotations

import json
import struct
import unittest
from pathlib import Path
from unittest.mock import patch

import numpy as np

from tools.house_lab import rivendell_landmarks, rivendell_r9, rivendell_small
from tools.meshy_kit import bridge_walk

ROOT = Path(__file__).resolve().parents[1]


class RivendellSmallTests(unittest.TestCase):
    def test_check_current(self) -> None:
        self.assertEqual(0, rivendell_small.main(["--check"]))

    def test_glb_invariants(self) -> None:
        limits = (
            ("rivendell.glb", rivendell_small.LOD0_LIMIT),
            ("rivendell_LOD1.glb", rivendell_small.LOD1_LIMIT),
            ("rivendell_LOD2.glb", rivendell_small.LOD2_LIMIT),
        )
        for name, limit in limits:
            path = ROOT / "assets/house_parts/small_towns" / name
            self.assertTrue(path.exists(), str(path))
            raw = path.read_bytes()
            jlen = struct.unpack_from("<I", raw, 12)[0]
            j = json.loads(raw[20:20 + jlen].decode("utf-8"))
            blob = raw[28 + jlen:]
            v_acc, n_acc, c_acc, i_acc = j["accessors"]
            self.assertAlmostEqual(0.0, float(v_acc["min"][1]), places=4)
            v = np.frombuffer(blob, dtype="<f4", count=v_acc["count"] * 3, offset=j["bufferViews"][0]["byteOffset"]).reshape(-1, 3)
            n = np.frombuffer(blob, dtype="<f4", count=n_acc["count"] * 3, offset=j["bufferViews"][1]["byteOffset"]).reshape(-1, 3)
            idtype = "<u2" if i_acc["componentType"] == 5123 else "<u4"
            idx = np.frombuffer(blob, dtype=idtype, count=i_acc["count"], offset=j["bufferViews"][3]["byteOffset"]).reshape(-1, 3)
            self.assertLessEqual(len(idx), limit)
            e1 = v[idx[:, 1]] - v[idx[:, 0]]
            e2 = v[idx[:, 2]] - v[idx[:, 0]]
            cr = np.cross(e1, e2)
            navg = n[idx[:, 0]] + n[idx[:, 1]] + n[idx[:, 2]]
            bad = int(np.sum(np.sum(cr * navg, axis=1) <= 0.0))
            self.assertEqual(0, bad, name)
            colours = np.frombuffer(blob, dtype="<f4", count=c_acc["count"] * 4,
                                    offset=j["bufferViews"][2]["byteOffset"]).reshape(-1, 4)
            palette = np.array(rivendell_small.GLASS_PALETTE)
            glass = np.any(np.all(np.isclose(colours[:, None, :3], palette[None], atol=1e-5), axis=2), axis=1)
            self.assertGreater(int(np.count_nonzero(glass)), 100, name)
            roof = v[glass]
            centre = -np.array(rivendell_small.OBSERVATORY_CENTRE)
            np.testing.assert_allclose((roof[:, [0, 2]].min(axis=0) + roof[:, [0, 2]].max(axis=0)) / 2, centre, atol=1e-5)
            self.assertTrue((n[glass, 1] > 0).all(), name)
            outward = n[glass][:, [0, 2]] * (roof[:, [0, 2]] - centre)
            self.assertTrue((outward.sum(axis=1) > 0).all(), name)
            self.assertGreater(float(roof[:, 1].max()), 3.85)

    def test_house_roofs_leave_the_glass_dome_exposed(self) -> None:
        self.assertEqual(rivendell_small.observatory_plan(), rivendell_r9.observatory_roof())
        centre = -np.array(rivendell_small.OBSERVATORY_CENTRE)
        half = rivendell_small.OBSERVATORY_HALF
        x = np.linspace(centre[0] - half, centre[0] + half, 61)
        z = np.linspace(centre[1] - half, centre[1] + half, 61)
        palette = np.array(rivendell_small.GLASS_PALETTE)
        for detail in range(3):
            house, dome = rivendell_small.MeshBuilder(), rivendell_small.MeshBuilder()
            rivendell_small.add_main_house_roofs(house, 1.66 if detail == 0 else 1.55, detail)
            rivendell_small.add_observatory(dome, detail)
            colours = np.array(dome.cols)
            glass = np.any(np.all(np.isclose(colours[:, None, :3], palette[None], atol=1e-5), axis=2), axis=1)
            faces = np.array(dome.indices).reshape(-1, 3)
            with patch.object(bridge_walk, "UP_FACING", 0.0):
                glass_y = bridge_walk.heights(np.array(dome.verts), faces[glass[faces].all(axis=1)], x, z)
                roof_y = bridge_walk.heights(np.array(house.verts), np.array(house.indices).reshape(-1, 3), x, z)
            overlap = np.isfinite(glass_y) & np.isfinite(roof_y)
            self.assertTrue(overlap.any())
            self.assertTrue((glass_y[overlap] > roof_y[overlap]).all())

    def test_stand_ins_match_the_regenerated_geometry(self) -> None:
        records = json.loads((ROOT / "data/render/model_stand_ins.json").read_text())["models"]
        for name in ("rivendell.glb", "rivendell_LOD1.glb", "rivendell_LOD2.glb"):
            path = ROOT / "assets/house_parts/small_towns" / name
            self.assertEqual(records[f"res://{path.relative_to(ROOT)}"], rivendell_landmarks.model_stand_in_row(path, "block"))

    def test_gem_row(self) -> None:
        gh = json.loads((ROOT / "data/overlays/gems_hand.json").read_text(encoding="utf-8"))
        row = next(g for g in gh["gems"] if g.get("id") == "gem.rivendell-house")
        self.assertEqual("rivendell_small", row.get("piece"))
        self.assertEqual("building:rivendell-small", row.get("model"))
        self.assertEqual([], row.get("parts"))
        self.assertEqual([[386, -76]], row.get("cells"))


if __name__ == "__main__":
    unittest.main()
