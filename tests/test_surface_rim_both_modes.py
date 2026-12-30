"""Both surface modes publish one plate shape (FIX.373): every room's blob plate in surface.json carries its `rim`
(surface_plates.rim_of(), the edge the client and the shape checks read) whether the solve was quick or release. The plates
come from one writer (bake/surface/surface_outputs.py surface_documents()), which the mode does not reach; a quick bake without
rims (the nightly's height_invariants_smoke@quick stopping on `p["rim"]`) can only be a stale one, which tests/test_support.gd
refuses.

    python3 -m unittest tests.test_surface_rim_both_modes
"""
import os
import sys
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
from bake.surface import surface_bake as sb  # noqa: E402
from bake.surface.surface_outputs import plate_rims, surface_documents  # noqa: E402
from bake.surface.surface_plates import RIM_BEARINGS  # noqa: E402


def room(i, x, y, f):
    return {"id": i, "x": x, "y": y, "terrain": "FIELD", "f": f, "exits": [], "sides": "FFFF", "name": "A Field"}


class BothModesWriteRims(unittest.TestCase):
    def test_every_blob_plate_has_a_rim_in_quick_and_release(self):
        box = {"west": 0, "east": 15, "south": 0, "north": 7}
        C = sb.build_constraints(sb.synthetic(box, [room(str(x), x, 3, 10.0 + 0.3 * x) for x in range(4, 9)], land=10.0), 1, lambda m: None)
        plates = {}
        for mode in ("quick", "release"):
            doc, _ = surface_documents(C, mode, {}, plate_rims(C, 1))
            self.assertEqual(doc["mode"], mode)
            blobs = {k: p for k, p in doc["plates"].items() if p.get("kind", "blob") == "blob"}
            self.assertTrue(blobs, "the rooms make blob plates")
            for k, p in blobs.items():
                self.assertEqual(len(p.get("rim") or ()), RIM_BEARINGS, "plate %s in the %s mode has its rim" % (k, mode))
            plates[mode] = doc["plates"]
        self.assertEqual(plates["quick"], plates["release"], "the plates do not depend on the mode")


if __name__ == "__main__":
    unittest.main()
