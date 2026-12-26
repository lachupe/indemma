import os
import sys
import tempfile
import unittest
from types import SimpleNamespace

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.props import moorings
from bake.side_pieces import frame_land as fl


def _make_land(west=0, north=2, wide=4, deep=4, per=8, water_level=-1.2, wet_mask=None):
    h_rows, w_cols = deep * per, wide * per
    height = np.full((h_rows, w_cols), 0.0, dtype=np.float32)
    kind = np.full((h_rows, w_cols), fl.OPEN, dtype=np.uint8)
    water = np.zeros((h_rows, w_cols), dtype=np.uint8)
    face = np.zeros((h_rows, w_cols), dtype=np.uint8)
    storey = np.zeros((h_rows, w_cols), dtype=np.int8)
    if wet_mask is not None:
        for iy in range(h_rows):
            for ix in range(w_cols):
                lx = west + (ix + 0.5) / per
                ly = north + 1.0 - (iy + 0.5) / per
                if wet_mask(lx, ly):
                    kind[iy, ix] = fl.WATER
                    water[iy, ix] = 1
                    height[iy, ix] = water_level - 0.8
    return fl.Land(
        west=west, north=north, wide=wide, deep=deep, base=0.0, storeys=(0,),
        height=height, kind=kind, face=face, water=water, storey=storey,
        bodies=[{"id": 1, "kind": "sea", "level": water_level, "rooms": []}],
    )


class TestMooredWaterfront(unittest.TestCase):
    def test_wet_side_height_equals_water_surface_and_dry_side_excluded(self):
        land = _make_land(water_level=-1.2, wet_mask=lambda lx, ly: lx < 1.5)
        found = moorings.frame_land_moorings(land, 8, (1.0, 0.0, 1.0, 1.0), 0.0, [0, 1, 2, 3])
        self.assertEqual(len(found), 1)
        self.assertEqual(found[0]["side"], 0)
        self.assertAlmostEqual(found[0]["level"], -1.2, places=3)
        self.assertEqual(found[0]["signs"], [1, -1])

    def test_half_wet_side_moors_only_on_wet_half(self):
        land = _make_land(water_level=-1.2, wet_mask=lambda lx, ly: lx < 1.5 and ly > 1.0)
        found = moorings.frame_land_moorings(land, 8, (1.0, 0.0, 1.0, 1.0), 0.0, [0])
        self.assertEqual(len(found), 1)
        self.assertEqual(found[0]["side"], 0)
        self.assertEqual(found[0]["signs"], [1])

    def test_no_mooring_over_dry_land(self):
        land = _make_land(water_level=-1.2, wet_mask=lambda lx, ly: False)
        found = moorings.frame_land_moorings(land, 8, (1.0, 0.0, 1.0, 1.0), 0.0, [0, 1, 2, 3])
        self.assertEqual(found, [])

    def test_no_afloat_without_spot_in_overlay(self):
        from bake.layout_py import map_elevation, map_layout as ml

        land = _make_land(water_level=-1.2, wet_mask=lambda lx, ly: False)
        raw = fl.encode({"space:quay": land})
        with tempfile.TemporaryDirectory() as tmp:
            with open(os.path.join(tmp, "frame_land.bin"), "wb") as handle:
                handle.write(raw)
            layout = SimpleNamespace(
                frames=SimpleNamespace(frame_of={"10": "space:quay"}),
                rects=SimpleNamespace(realised={}, sizes={}, centres={}),
                places=SimpleNamespace(local={"10": (1, 0, 0)}),
            )
            catalogue = SimpleNamespace(
                props={"rooms": {"10": {"terrain": "CITY", "server_id": "100"}}},
                room_key=lambda rid: "mume:100",
            )
            overlay = SimpleNamespace(props={"data": {"rooms": {"mume:100": {
                "waterfront": {"kind": "quay", "deck": "stone", "water_sides": ["west"]},
                "baked_props": [{"prop": "boat_afloat", "origin": "reading"}],
            }}}})
            orig_beside = ml.beside
            orig_floor = map_elevation.room_floor
            try:
                ml.beside = lambda l, r, s: []
                map_elevation.room_floor = lambda l, r: 0.0
                moorings.resolve_overlay_moorings(layout, catalogue, overlay, tmp)
            finally:
                ml.beside = orig_beside
                map_elevation.room_floor = orig_floor
            item = overlay.props["data"]["rooms"]["mume:100"]["baked_props"][0]
            self.assertEqual(item["prop"], "boat")
            self.assertNotIn("moorings", item)


if __name__ == "__main__":
    unittest.main()
