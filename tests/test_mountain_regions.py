"""Mountains by region (FEAT.91 package 14):
  - bake/inputs/regions.py: an area's `land` is its region's with the area's own over it, key by key; the form knobs default where no
    land says, are held to their ranges; every shipped land row has valid colours, knobs in range and its evidence; face_kinds
    reads a room's region through regions.region_of_areas() (the one place);
  - bake/mountain/field.py terrace(): strength 0 leaves the land, 1 steps it (treads nearly level, short risers), never off the land by
    more than a step; form_cells(): a room's knobs over its rect, the defaults far from any room, eased between.

    python3 -m unittest tests.test_mountain_regions
"""
import json
import os
import re
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import numpy as np  # noqa: E402
from bake.inputs import regions  # noqa: E402
from bake.mountain import field as mountain  # noqa: E402

DATA = {
    "regions": {"high": {"land": {"rock": "5d6064", "strata_dip": 0.6, "form": {"ridge": 1.2, "terrace": 0.0}}}, "plain": {}},
    "areas": {"the Peaks": {"region": "high"}, "the Red Pass": {"region": "high", "land": {"rock": "6e4d43", "form": {"spires": 9.0}}},
              "the Fields": {"region": "plain"}},
}


class Regions(unittest.TestCase):
    def test_area_over_region(self):
        self.assertEqual(regions.land_of_area("the Peaks", DATA)["rock"], "5d6064")
        red = regions.land_of_area("the Red Pass", DATA)
        self.assertEqual(red["rock"], "6e4d43")
        self.assertEqual(red["strata_dip"], 0.6, "the region's keys the area does not say stay")
        self.assertEqual(regions.land_of_area("the Fields", DATA), {})
        self.assertEqual(regions.land_of_area("nowhere", DATA), {})

    def test_form_defaults_and_range(self):
        self.assertEqual(regions.form_of_area("the Fields", DATA), regions.FORM_DEFAULT)
        red = regions.form_of_area("the Red Pass", DATA)
        self.assertEqual(red["spires"], 2.0, "held to its range")
        self.assertEqual(regions.form_of_area("the Peaks", DATA)["ridge"], 1.2)

    def test_a_rooms_own_form_over_its_areas(self):
        data = dict(DATA, rooms={"mume:7": {"land": {"form": {"spires": 0.0, "knolls": -3.0}}}})
        dale = regions.form_of_room({"area": "the Red Pass", "server": "7"}, data)
        self.assertEqual((dale["spires"], dale["knolls"], dale["ridge"]), (0.0, 0.0, 1.0), "its own keys, held to their range; the rest its area's")
        self.assertEqual(regions.form_of_room({"area": "the Red Pass", "server": "8"}, data), regions.form_of_area("the Red Pass", data))
        self.assertEqual(regions.form_of_room({"area": "the Red Pass", "server": ""}, data), regions.form_of_area("the Red Pass", data))

    def test_shipped_rows(self):
        data = regions.load()
        colour = re.compile(r"^[0-9a-fA-F]{6}$")
        rows = [r.get("land") for r in data["regions"].values()] + [a.get("land") for a in data["areas"].values()]
        rows = [r for r in rows if r]
        self.assertGreaterEqual(len(rows), 8)
        for land in rows:
            self.assertTrue("rock" not in land or colour.match(land["rock"]), land)   # an area may leave the rock to its region
            self.assertTrue(0.0 <= land["strata_dip"] <= 2.0)
            self.assertTrue(land.get("evidence"))
            for key, value in land["form"].items():
                low, high = regions.FORM_RANGE[key]
                self.assertTrue(low <= value <= high, (key, value))
        # MAPEDIT.126/141: the pass is the Misty Mountains' grey; the red stone is Caradhras' own rooms' (`rooms`, land.rock).
        self.assertEqual(regions.land_of_area("the Redhorn Pass")["rock"], "5d6064", "the pass the Misty Mountains' grey")
        with open(regions.REGIONS, encoding="utf-8") as handle:
            red = [row for row in json.load(handle)["rooms"].values() if (row.get("land") or {}).get("rock") == "6a5651"]
        self.assertGreaterEqual(len(red), 20, "Caradhras' rooms keep the Redhorn's red stone")
        self.assertTrue(all("Caradhras" in row["note"] and "Undo" in row["note"] for row in red))

    def test_face_kinds_reads_here(self):
        source = open(os.path.join(os.path.dirname(__file__), "..", "bake", "planes", "face_kinds.py")).read()
        self.assertIn("region_of_areas()", source)
        self.assertNotIn("regions.json", source.split("def load_rooms")[1].split("def ")[0])


class Forms(unittest.TestCase):
    def test_terrace(self):
        h = np.linspace(0.0, 60.0, 601, dtype=np.float32)
        low = np.zeros_like(h)
        none = mountain.terrace(h, low, 0.0, np.zeros_like(h))
        self.assertTrue(np.allclose(none, h))
        whole = mountain.terrace(h, low, 1.0, np.zeros_like(h))
        self.assertLess(float(np.abs(whole - h).max()), mountain.TERRACE_STEP)
        rise = np.diff(whole)
        # treads: most of the way nearly level; risers: short and steep
        self.assertGreater(float((rise < 0.04).mean()), 0.5)
        self.assertGreater(float(rise.max()), 0.2)
        self.assertTrue(np.all(rise >= -1e-4), "never falls going up")

    def test_form_cells(self):
        box = {"west": 0, "east": 19, "south": 0, "north": 9}
        rooms = [((2.5, 4.5, 1.0, 1.0), "MOUNTAINS", 0.0)]
        forms = [{"ridge": 1.8, "spires": 1.0, "knolls": 1.0, "terrace": 0.6}]
        cells = mountain.form_cells(box, rooms, forms)
        a, b = box["north"] - 5, 3 - box["west"]
        self.assertGreater(float(cells["ridge"][a, b]), 1.4, "a lone room keeps most of its knobs")
        self.assertGreater(float(cells["terrace"][a, b]), 0.3)
        self.assertAlmostEqual(float(cells["ridge"][a, 19]), 1.0, places=3)
        self.assertAlmostEqual(float(cells["terrace"][a, 19]), 0.0, places=3)
        # a place's relief stands whole on its own cells among rooms that keep theirs (Mirrormere's dale: the blend left it 0.7)
        ring = [((x - 0.5, y - 0.5, 1.0, 1.0), "MOUNTAINS", 0.0) for x in range(3, 8) for y in range(3, 8)]
        place = mountain.form_cells(box, ring, [{"relief": 0.0} if (x, y) in ((5, 5), (6, 5)) else {} for x in range(3, 8) for y in range(3, 8)])
        self.assertEqual((float(place["relief"][box["north"] - 5, 5]), float(place["relief"][box["north"] - 5, 6])), (0.0, 0.0))
        self.assertEqual(float(place["relief"][box["north"] - 3, 3]), 1.0, "the rooms round it keep theirs")

    def test_relief_off_by_place(self):
        # the `relief` knob scales the whole relief (Mirrormere's dale, 2026-11-02: lower ridges alone left its corner cones, 92 to 86):
        # the same made-up mountain with its rooms' relief 0 and spires 0 takes none; the rest of the map keeps its own
        box = {"west": 0, "east": 9, "south": 0, "north": 9}
        yt = 9.5 - (np.arange(20) + 0.5) / 2
        coarse = np.repeat((20.0 + 60.0 * np.exp(-((yt - 5.0) ** 2) / 8.0))[:, None], 20, 1).astype(np.float32)
        rooms = [((x - 0.5, y - 0.5, 1.0, 1.0), "MOUNTAINS", 70.0) for x in (3, 4, 5) for y in (4, 5, 6)]
        walks = [((x, y), (x + 1, y)) for x in (3, 4) for y in (4, 5, 6)]
        whole, _ = mountain.MountainField.build(box, coarse, None, rooms, 2, say=lambda *_: None, walks=walks)
        off, _ = mountain.MountainField.build(box, coarse, None, rooms, 2, say=lambda *_: None, walks=walks,
                                              forms=[dict(regions.FORM_DEFAULT, relief=0.0, spires=0.0)] * len(rooms))
        a, b = 4 * (9 - 5), 4 * 4                          # the block's middle cell, mid grid
        self.assertGreater(float(np.abs(whole.relief).max()), 3.0)
        self.assertLess(float(np.abs(off.relief[a - 4:a + 8, b - 4:b + 8]).max()), 0.5, "no relief on the rooms that turn it off")


if __name__ == "__main__":
    unittest.main()
