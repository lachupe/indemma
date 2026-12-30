import itertools
import json
import math
from pathlib import Path
from unittest import TestCase

from bake.room_rules.room_facts import props_shown

DATA = Path(__file__).resolve().parents[1] / "data"
ROOM = "mm:17808"
PALE = "dwarf_king_statue_b_marble"
PLAIN = "dwarf_king_statue_b"
BODY = 0.3
PIER_HALF = 0.87
KEPT_OFF = 0.6 + 0.15
SOUTH_DOOR, NORTH_DOOR, CENTRE = (0.0, -8.0), (0.0, 8.0), (0.0, 0.0)
SPOTS = (SOUTH_DOOR, NORTH_DOOR, CENTRE, (0.0, -3.0), (0.0, 3.0), (-0.67, 3.37), (-1.34, 6.8))


def load(name):
    return json.loads((DATA / name).read_text(encoding="utf-8"))


def gap(at, box):
    return math.hypot(max(box[0] - at[0], 0.0, at[0] - box[1]), max(box[2] - at[1], 0.0, at[1] - box[3]))


def walk_gap(start, end, box, steps=400):
    return min(gap((start[0] + (end[0] - start[0]) * i / steps, start[1] + (end[1] - start[1]) * i / steps), box) for i in range(steps + 1))


class HallOfHeroesStatue(TestCase):
    @classmethod
    def setUpClass(cls):
        cls.row = load("overlays/readings.json")["rooms"][ROOM]
        cls.pieces = load("props/imported_pieces.json")["pieces"]
        read = {"baked_props": [{"prop": "statue", "size": "massive"}]}
        cls.shown = props_shown.shown_items("17808", dict(cls.row, **read))
        cls.statues = [item for item in cls.shown if item["prop"].startswith("statue")]
        cls.columns = [item["at"] for item in cls.shown if item["prop"] == "column"]

    def footprint(self):
        statue, = self.statues
        piece = self.pieces[statue["pieces"][0]]
        self.assertEqual(statue["facing"], 180)
        scale = statue["height"] / piece["height"]
        east, north = statue["at"]
        half_wide, half_deep = piece["width"] * scale / 2, piece["depth"] * scale / 2
        return east - half_wide, east + half_wide, north - half_deep, north + half_deep

    def test_one_tall_statue_on_the_floor_facing_south(self):
        statue, = self.statues
        self.assertEqual((statue["anchor"], statue["height"], statue["facing"], statue["pieces"]), ("floor", 4.2, 180, [PALE]))

    def test_it_stands_in_the_central_bay_between_the_piers(self):
        west, east, south, north = self.footprint()
        self.assertEqual(self.statues[0]["at"], [1.95, 0.0])
        self.assertLess(max(abs(south), abs(north)), 4.8 - PIER_HALF)
        self.assertGreater(min(abs(at[0]) for at in self.columns) - PIER_HALF - east, 1.0)

    def test_no_walk_passes_through_it(self):
        box = self.footprint()
        for start, end in itertools.combinations(SPOTS, 2):
            self.assertGreater(walk_gap(start, end, box), BODY, (start, end))

    def test_nobody_is_stood_in_its_base(self):
        west, east, south, north = self.footprint()
        middle, radius = (west + east) / 2, load("props/rules.json")["kinds"]["statue"]["footprint"]
        reach = (north - south) / 2 - radius
        self.assertGreater(reach, 0.0)
        for corner in itertools.product((west, east), (south, north)):
            held = min(math.dist(corner, (middle, end)) for end in (-reach, reach))
            self.assertGreater(radius + KEPT_OFF - held, BODY - 0.01, corner)

    def test_the_six_columns_stay(self):
        self.assertEqual(sorted(map(tuple, self.columns)), sorted(itertools.product((-5.2, 5.2), (-4.8, 0.0, 4.8))))

    def test_carved_panels_over_flagstones(self):
        said = self.row["materials"]
        read = load("overlays/readings_materials.json")["rooms"][ROOM]["materials"]
        self.assertEqual((said["floor"], said["floor_look"]), ("flagstones", "temple_panels"))
        for part in ("culture", "family", "walls", "roof"):
            self.assertEqual(said[part], read[part], part)

    def test_only_the_pale_entry_is_brightened(self):
        pale, plain = self.pieces[PALE], self.pieces[PLAIN]
        self.assertGreater(pale["gain"], 1.0)
        self.assertNotIn("gain", plain)
        for part in ("path", "width", "depth", "height", "centre"):
            self.assertEqual(pale[part], plain[part], part)
