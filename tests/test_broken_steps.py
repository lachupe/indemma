import json
import unittest
from pathlib import Path

from bake.room_rules.room_facts.catalogue import Catalogue

ROOT = Path(__file__).resolve().parents[1]
STAIR = r"\b(stair|staircase|stairway|step)s?\b"
HARM = r"\b(broken|cracked|crumbl\w*|collaps\w*)\b"


class BrokenStepRows(unittest.TestCase):
    def setUp(self):
        self.table = json.loads((ROOT / "data/house_kit/dwarven_stairs.json").read_text(encoding="utf-8"))
        self.catalogue = Catalogue.read(str(ROOT / "data/map"))

    def test_every_broken_stair_is_called_broken_by_its_room_words(self):
        rows = self.table["broken"]["rows"]
        self.assertTrue(rows)
        for key, row in rows.items():
            with self.subTest(key):
                said = " ".join(self.catalogue.field(row["words"], "description").split())
                self.assertIn(row["quote"], said)
                self.assertRegex(row["quote"].lower(), STAIR)
                self.assertRegex(row["quote"].lower(), HARM)

    def test_the_words_of_a_row_belong_to_an_end_of_that_stair(self):
        for key, row in self.table["broken"]["rows"].items():
            room, direction = key.split()
            with self.subTest(key):
                self.assertIn(direction, ("up", "down"))
                if row["words"] != room:
                    self.assertIn(row["words"], [str(target) for target in self.catalogue.targets(room, direction)])

    def test_every_drawing_of_a_room_stair_asks_whether_it_is_broken(self):
        sources = {str(path.relative_to(ROOT)): path.read_text(encoding="utf-8") for path in (ROOT / "src").rglob("*.gd")}
        calls = {path: [line for line in source.splitlines() if "KitStair.laid(" in line] for path, source in sources.items()}
        drawing = {path for path, lines in calls.items() if lines}
        self.assertLessEqual({"src/runtime/rooms/room_way_plan.gd", "src/runtime/features/far_ways.gd"}, drawing)
        for path in sorted(drawing):
            for call in calls[path]:
                with self.subTest(path):
                    self.assertRegex(call.split("KitStair.laid(")[1], r"(BROKEN|\bbroken)\b")
        for path in ("src/runtime/rooms/room_ways_builder.gd", "src/runtime/features/far_ways.gd"):
            with self.subTest(path):
                self.assertIn("KitStair.broken_at(", sources[path])

    def test_the_broken_part_is_in_the_repository(self):
        name = self.table["parts"]["broken"]
        self.assertTrue((ROOT / "assets/house_parts/dwarven" / (name + ".glb")).is_file())


if __name__ == "__main__":
    unittest.main()
