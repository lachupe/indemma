import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from texture_imports import glb_document, model_pictures

DATA = json.loads((ROOT / "data/render/plant_colours.json").read_text(encoding="utf-8"))
TABLE = DATA["groups"]
MODELS = DATA["models"]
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
        self.listed = set(MODELS)
        self.keys = {key_of(row["path"]): name for name, row in PIECES.items() if row.get("path")}

    def test_a_listed_model_is_an_installed_piece_in_a_known_group(self):
        self.assertEqual([key for key in MODELS if key not in self.keys], [])
        self.assertEqual([key for key, group in MODELS.items() if group not in TABLE], [])

    def test_a_share_is_a_part_of_the_own_colour(self):
        for name, group in TABLE.items():
            self.assertTrue(0.0 < group["share"] <= 1.0, name)

    def test_only_living_vegetation_takes_the_shared_reduction(self):
        self.assertNotIn("vegetation", DATA)
        for name, group in TABLE.items():
            self.assertIs(group.get("living", True), name not in {"dead_wood", "straw", "mushrooms"}, name)

    def test_a_light_only_dims(self):
        for name, group in TABLE.items():
            self.assertTrue(0.0 < group.get("light", 1.0) <= 1.0, name)

    def test_every_group_holds_a_model(self):
        self.assertEqual(sorted(set(TABLE) - set(MODELS.values())), [])

    def test_every_listed_model_and_texture_is_on_disk(self):
        missing = []
        for key in MODELS:
            model = ROOT / PIECES[self.keys[key]]["path"].removeprefix("res://")
            if not model.is_file():
                missing.append(key)
                continue
            pictures, _ = model_pictures(model)
            linked = {(model.parent / image["uri"]).resolve() for image in glb_document(model).get("images", [])
                      if image.get("uri") and not image["uri"].startswith("data:")}
            if not pictures or not linked.issubset(pictures) or not all(file.is_file() for file in pictures):
                missing.append(key)
        self.assertEqual(missing, [])

    def test_no_other_model_is_taken_for_a_plant(self):
        taken = [name for name, row in PIECES.items() if row.get("path") and model_in(row["path"], self.listed)
                 and key_of(row["path"]) not in self.listed]
        self.assertEqual(taken, [])

    def test_every_tree_of_the_woods_is_a_plant(self):
        trees = {word for word in words(TRIAL) if word in PIECES}
        self.assertTrue(trees)
        self.assertEqual(sorted(name for name in trees if key_of(PIECES[name]["path"]) not in self.listed), [])


if __name__ == "__main__":
    unittest.main()
