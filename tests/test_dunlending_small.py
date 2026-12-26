from __future__ import annotations

import json
import struct
import unittest
from pathlib import Path

import numpy as np

from tools.house_lab import dunlending_small

ROOT = Path(__file__).resolve().parents[1]


class DunlendingSmallTests(unittest.TestCase):
    def test_check_current(self) -> None:
        self.assertEqual(0, dunlending_small.main(["--check"]))

    def test_glb_invariants(self) -> None:
        limits = (
            ("dunlending_village.glb", dunlending_small.LOD0_LIMIT, True),
            ("dunlending_village_LOD1.glb", dunlending_small.LOD1_LIMIT, True),
            ("dunlending_village_LOD2.glb", dunlending_small.LOD2_LIMIT, False),
        )
        for name, limit, strict in limits:
            path = ROOT / "assets/house_parts/small_towns" / name
            self.assertTrue(path.exists(), str(path))
            raw = path.read_bytes()
            jlen = struct.unpack_from("<I", raw, 12)[0]
            j = json.loads(raw[20:20 + jlen].decode("utf-8"))
            blob = raw[28 + jlen:]
            v_acc, n_acc, _, i_acc = j["accessors"]
            self.assertAlmostEqual(0.0, float(v_acc["min"][1]), places=4)
            v = np.frombuffer(blob, dtype="<f4", count=v_acc["count"] * 3, offset=j["bufferViews"][0]["byteOffset"]).reshape(-1, 3)
            n = np.frombuffer(blob, dtype="<f4", count=n_acc["count"] * 3, offset=j["bufferViews"][1]["byteOffset"]).reshape(-1, 3)
            self.assertLessEqual(float(np.max(np.abs(v[:, 0]))), dunlending_small.YARD_HALF + 1e-4, name)
            self.assertLessEqual(float(np.max(np.abs(v[:, 2]))), dunlending_small.YARD_HALF + 1e-4, name)
            idtype = "<u2" if i_acc["componentType"] == 5123 else "<u4"
            idx = np.frombuffer(blob, dtype=idtype, count=i_acc["count"], offset=j["bufferViews"][3]["byteOffset"]).reshape(-1, 3)
            if strict:
                self.assertLess(len(idx), limit)
            else:
                self.assertLessEqual(len(idx), limit)
            e1 = v[idx[:, 1]] - v[idx[:, 0]]
            e2 = v[idx[:, 2]] - v[idx[:, 0]]
            cr = np.cross(e1, e2)
            areas = 0.5 * np.linalg.norm(cr, axis=1)
            self.assertEqual(0, int(np.sum(areas < 1e-10)), name)
            navg = n[idx[:, 0]] + n[idx[:, 1]] + n[idx[:, 2]]
            bad = int(np.sum(np.sum(cr * navg, axis=1) <= 0.0))
            self.assertEqual(0, bad, name)

    def test_rebuild_deterministic(self) -> None:
        import tempfile
        with tempfile.TemporaryDirectory() as td:
            out = Path(td)
            self.assertEqual(0, dunlending_small.main(["--out", str(out)]))
            for name in ("dunlending_village.glb", "dunlending_village_LOD1.glb", "dunlending_village_LOD2.glb"):
                committed = (ROOT / "assets/house_parts/small_towns" / name).read_bytes()
                rebuilt = (out / name).read_bytes()
                self.assertEqual(committed, rebuilt, name)

    def test_gem_row(self) -> None:
        gh = json.loads((ROOT / "data/overlays/gems_hand.json").read_text(encoding="utf-8"))
        row = next(g for g in gh["gems"] if g.get("id") == "gem.dunlending-village")
        self.assertEqual("dunlending_village_small", row.get("piece"))
        self.assertEqual("building:dunlending-village-small", row.get("model"))
        self.assertEqual([], row.get("parts"))
        self.assertEqual([[328, -179]], row.get("cells"))
        self.assertEqual("palisade", row.get("enclosure", {}).get("kind"))
        self.assertEqual("north", row.get("enclosure", {}).get("gate_side"))


if __name__ == "__main__":
    unittest.main()
