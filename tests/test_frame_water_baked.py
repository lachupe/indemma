"""After the bake, every frame's water in data/world/frame_land.bin keeps the instance study's river rules (bake/side_pieces/frame_land.py
water_faults(): one body through water gates, every open room of water on its body, a body the world's water runs through not still, a
bank past a river that opens on the world, no course on a cell line). The drawn check of the fact `frame.water_body`. Skipped where the
file was made before the rules (its header has no `water_rules`: NEEDS BAKE); a rule, not map state: no room or count is held."""
# reads: world
import os
import unittest

from bake.coarse_plan import plan_world as pw
from bake.side_pieces import frame_land as fl

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORLD = os.path.join(ROOT, "data", "world")


class FrameWaterBaked(unittest.TestCase):

    def test_every_frames_water_keeps_the_rules(self):
        path, edges = os.path.join(WORLD, "frame_land.bin"), os.path.join(WORLD, "edges.json.gz")
        if not (os.path.exists(path) and os.path.exists(edges)):
            self.skipTest("data/world holds no frame_land.bin or edges.json.gz")
        with open(path, "rb") as handle:
            head, lands = fl.decode(handle.read())
        if int(head.get("water_rules", 0)) < fl.WATER_RULES:
            self.skipTest("frame_land.bin was made before the bodies' rules (water_rules %s; NEEDS BAKE)" % head.get("water_rules"))
        frames = pw.read_edges(edges).get("frames") or {}
        bad = {}
        for fid, land in sorted(lands.items()):
            if fid not in frames:
                continue
            faults = {k: v for k, v in fl.water_faults(land, frames[fid]["rooms"]).items() if v}
            if faults:
                bad[fid] = faults
        self.assertEqual(bad, {}, "frames whose water breaks the rules")


if __name__ == "__main__":
    unittest.main()
