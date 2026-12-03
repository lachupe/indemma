"""A storey's and a door's height by people: one file, data/folk_sizes.json (bake/folk.py, ADR 0215). Rules, not map state."""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake import building_fronts as bf  # noqa: E402
from bake import folk  # noqa: E402
from bake.cave_shell import rooms  # noqa: E402


class FolkSizes(unittest.TestCase):
    def test_every_row_has_its_door_least_under_most_and_a_storey(self):
        for name in folk.table()["folks"]:
            s = folk.size_of(name)
            self.assertGreater(s["k"], 0.0, name)
            self.assertLess(s["door_tall"][0], s["door_tall"][1], name)
            self.assertLess(s["door_wide"][0], s["door_wide"][1], name)
            self.assertAlmostEqual(s["one_storey"], s["storey"] + s["rise"], places=6)

    def test_every_culture_word_the_bake_reads_has_a_row(self):
        words = set(bf.CULTURE_OF.values()) | set(bf.CULTURE_OF) | {k for picks in (bf.TOWER_LOOK, bf.HOUSE_LOOK, bf.GATE_LOOK) for k in picks if k}
        for word in words:
            self.assertTrue(folk.folk_of(bf.culture_of(word)) or folk.folk_of(word), word)

    def test_an_unknown_folk_reads_the_default_row(self):
        self.assertEqual(folk.size_of("no such people")["folk"], folk.table()["default"])
        self.assertEqual(folk.size_of("")["folk"], folk.table()["default"])

    def test_a_cave_hollow_takes_its_folks_columns_and_the_plain_cave_none(self):
        self.assertEqual(rooms.folk_size(""), rooms.Size())
        for name, row in folk.table()["folks"].items():
            size = rooms.folk_size(name)
            sized = folk.table()["folks"][folk.size_as(name)]
            for key in folk.CAVE_KEYS:
                self.assertEqual(getattr(size, key), float((sized.get("cave") or {}).get(key, 1.0)), (name, key))

    def test_a_bigger_people_has_bigger_doors(self):
        self.assertGreater(folk.size_of("troll")["door_tall"][1], folk.size_of("mannish")["door_tall"][1])
        self.assertGreater(folk.size_of("mannish")["door_tall"][1], folk.size_of("dwarven")["door_tall"][1])


if __name__ == "__main__":
    unittest.main()
