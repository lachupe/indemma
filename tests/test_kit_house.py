import json
import math
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.planes import building_size  # noqa: E402
from bake.room_rules import model_doors  # noqa: E402
from bake.room_rules.side_records import kit_house  # noqa: E402
from tools.house_lab import plain_houses  # noqa: E402

COMPASS = {"west": (-1, 0), "north": (0, -1), "east": (1, 0), "south": (0, 1)}
FACES = {"front": (0, 1), "back": (0, -1), "right": (1, 0), "left": (-1, 0)}
STORED = sorted(name.removesuffix(".json") for name in os.listdir(os.path.join(ROOT, "data", "house_kit", "plain")))


def turned(face, front):
    angle = math.atan2(*COMPASS[front])
    x, z = FACES[face]
    return round(x * math.cos(angle) + z * math.sin(angle)), round(-x * math.sin(angle) + z * math.cos(angle))


class Designs(unittest.TestCase):
    def test_the_face_a_side_meets_is_the_one_the_turned_model_shows_there(self):
        for front in COMPASS:
            for side in COMPASS:
                self.assertEqual(turned(model_doors.model_face(front, side), front), COMPASS[side], (front, side))

    def test_a_design_is_its_name(self):
        for name in STORED:
            self.assertEqual(kit_house.Design.read(name).name, name)

    def test_every_word_of_the_kinds_names_something_that_is_there(self):
        table = kit_house.kinds()
        self.assertLessEqual(set(table["names"].values()) | set(table["looks"].values()), set(table["types"]))
        self.assertLessEqual(set(table["read_walls"].values()) | set(table["said_walls"].values()) | set(table["own_walls"].values()), set(table["walls"]))
        self.assertEqual(set(table["own_walls"]), set(table["types"]))

    def test_a_stored_design_is_what_its_name_builds_and_the_door_table_says_the_same(self):
        for name in STORED:
            with self.subTest(name=name), open(os.path.join(ROOT, "data", "house_kit", "plain", name + ".json"), encoding="utf-8") as handle:
                kept = json.load(handle)
                self.assertEqual(kept, json.loads(json.dumps(plain_houses.built(name))))
                self.assertEqual(model_doors.standing_house(kit_house.FOLDER + name + ".json"), {k: kept[k] for k in ("size", "faces", "doorways")})
                self.assertEqual(building_size.model_size(kit_house.FOLDER + name + ".json"), tuple(kept["size"]))

    def test_a_house_has_a_leaf_in_its_outer_wall_on_every_way_out_and_none_elsewhere(self):
        for name in STORED:
            with self.subTest(name=name), open(os.path.join(ROOT, "data", "house_kit", "plain", name + ".json"), encoding="utf-8") as handle:
                rows = json.load(handle)["placements"]
                design = kit_house.Design.read(name)
                leaves = [row for row in rows if row["part"] == "door_leaf"]
                self.assertEqual(len(leaves), sum(len(faces) for faces in design.cells.values()))
                wide, deep = design.spread()
                want = sorted((face, x, z) for (x, z), faces in design.cells.items() for face in faces)
                got = []
                for leaf in leaves:
                    nx, nz = FACES[leaf["face"]]
                    walls = [row for row in rows if row["part"] == "plinth"]
                    rim = max(row["origin"][0] * nx + row["origin"][2] * nz for row in walls)
                    if len(design.cells) == wide * deep:
                        self.assertLess(abs(leaf["origin"][0] * nx + leaf["origin"][2] * nz - rim), 0.6)
                    self.assertAlmostEqual(leaf["origin"][1] - leaf["size"][1] / 2, 0.0, delta=0.1)
                    got.append((leaf["face"], min(range(wide), key=lambda x: abs((x - (wide - 1) / 2) * 16 - leaf["origin"][0])),
                                min(range(deep), key=lambda z: abs(-(z - (deep - 1) / 2) * 16 - leaf["origin"][2]))))
                self.assertEqual(sorted(got), want)


if __name__ == "__main__":
    unittest.main()
