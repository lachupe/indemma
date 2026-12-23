import json
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TABLE = json.loads((ROOT / "data/render/plant_colours.json").read_text(encoding="utf-8"))["groups"]
PIECES = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
TRIAL = json.loads((ROOT / "data/props/tree_trial.json").read_text(encoding="utf-8"))


def key_of(path):
    file = Path(path)
    return f"{file.parent.name}/{file.stem}"


def model_in(path, listed):
    key = key_of(path)
    folder = key.index("/")
    while key and key not in listed:
        cut = key.rfind("_")
        key = key[:cut] if cut > folder else ""
    return key


def words(value):
    if isinstance(value, dict):
        for name, held in value.items():
            if name != "_comment":
                yield from words(held)
    elif isinstance(value, list):
        for held in value:
            yield from words(held)
    elif isinstance(value, str):
        yield value


class PlantColours(unittest.TestCase):
    def setUp(self):
        self.names = [name for group in TABLE.values() for name in group["pieces"]]
        self.listed = {key_of(PIECES[name]["path"]) for name in self.names if name in PIECES}

    def test_a_piece_is_known_and_in_one_group(self):
        self.assertEqual([name for name in self.names if name not in PIECES], [])
        self.assertEqual(len(self.names), len(set(self.names)))

    def test_a_share_is_a_part_of_the_own_colour(self):
        for name, group in TABLE.items():
            self.assertTrue(0.0 < group["share"] <= 1.0, name)

    def test_no_other_model_is_taken_for_a_plant(self):
        plants = set(self.names)
        taken = [name for name, row in PIECES.items() if name not in plants and row.get("path") and model_in(row["path"], self.listed)
                 and key_of(row["path"]) not in self.listed]
        self.assertEqual(taken, [])

    def test_every_tree_of_the_woods_is_a_plant(self):
        trees = {word for word in words(TRIAL) if word in PIECES}
        self.assertTrue(trees)
        self.assertEqual(sorted(trees - set(self.names)), [])


if __name__ == "__main__":
    unittest.main()
