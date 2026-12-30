from __future__ import annotations

import json
import re
import sys
import unittest
from pathlib import Path

import numpy as np

from bake.room_rules.room_facts.catalogue import Catalogue
from tools.house_lab import town_finish_parts as parts
from tools.plant_levels import Model

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))

import place_by_hand as hand  # noqa: E402

FOLDER = ROOT / "assets/house_parts/town_finish"
KITS = {"finish_smooth_rock": "smooth-rock", "finish_black_rock": "black-rock"}
PIECES = ("wall", "wall-half", "corner", "gate", "leaf")


def tones_of(data: bytes) -> np.ndarray:
    model = Model(data)
    held = [model.read(piece["attributes"]["COLOR_0"]) for mesh in model.doc["meshes"] for piece in mesh["primitives"]]
    tones = np.concatenate(held)[:, :3]
    return tones / 255 if tones.max() > 1.0 else tones


def read(path: str) -> dict:
    return json.loads((ROOT / path).read_text(encoding="utf-8"))


class SmoothRockTest(unittest.TestCase):
    def test_the_files_are_what_the_script_models(self):
        for name in KITS.values():
            for part in PIECES:
                full = f"{name}-{part}"
                rows, order = parts.PARTS[part](full, parts.KINDS[name]).rows()
                self.assertEqual((FOLDER / f"{full}.glb").read_bytes(), parts.R.glb(full, "town_rock", rows, order), full)

    def test_dressed_black_stone_is_the_old_stones_courses_in_black(self):
        kit = read("data/props/wall_kits.json")["kits"]["finish_black_stone"]
        named = set(re.findall(r"town_finish/black-stone-[a-z-]+", json.dumps(kit)))
        self.assertEqual(named, {f"town_finish/black-stone-{part}" for part in parts.DRESSED})
        for part in parts.DRESSED:
            data = (FOLDER / f"black-stone-{part}.glb").read_bytes()
            light = []
            for held in (data, (FOLDER.parent / "old_stone" / f"{part}.glb").read_bytes()):
                light.append(tones_of(held).mean())
            self.assertLess(light[0], light[1] / 8, part)
        for name, (part, white) in parts.dressed_files().items():
            self.assertEqual((FOLDER / f"{name}.glb").read_bytes(), parts.dressed(part, white), name)
        measured = read("data/doorway_openings.json")
        opening = measured["openings"]["house_parts/town_finish/black-stone-gate"]
        self.assertEqual(opening, measured["openings"]["house_parts/old_stone/gate"])
        leaf = measured["leaves"]["house_parts/mannish/door-leaf"]
        self.assertEqual((kit["own_leaf"]["file"], kit["own_leaf"]["pair"], leaf["shape"]), ("../house_parts/mannish/door-leaf", False, opening["shape"]))
        self.assertLess(0.0, opening["width"] - leaf["width"])
        self.assertLess(opening["width"] - leaf["width"], 0.2)
        self.assertLess(0.0, opening["height"] - leaf["height"])
        self.assertLess(opening["height"] - leaf["height"], 0.1)

    def test_black_stone_is_not_brown_and_only_its_white_mortar_is_pale(self):
        house = read("data/house_kit/materials.json")
        worn = house["pieces"][parts.DRESSED_FINISH]["base"]
        red, green, blue = bytes.fromhex(worn["colour"])
        self.assertLessEqual(red, green)
        self.assertLessEqual(green, blue)
        self.assertNotIn("wear_foot", house["materials"][worn["material"]])
        for name, (_part, white) in parts.dressed_files().items():
            tones = tones_of((FOLDER / f"{name}.glb").read_bytes())
            pale = tones[:, 0] > 0.5
            self.assertEqual(bool(pale.any()), white, name)
            self.assertLessEqual((tones[~pale, 0] - tones[~pale, 2]).max(), 0.005, name)
            self.assertLess(tones[~pale].max(), 0.1, name)

    def test_the_white_mortar_kit_differs_only_in_its_mortared_pieces(self):
        kits = read("data/props/wall_kits.json")["kits"]
        dark, white = (json.dumps(kits[kit]) for kit in ("finish_black_stone", "finish_black_stone_white_mortar"))
        self.assertEqual(white.replace("black-stone-white-", "black-stone-"), dark)
        self.assertEqual(set(re.findall(r"black-stone-white-([a-z-]+)", white)), set(parts.MORTARED))

    def test_the_rock_is_a_scan_and_black_rock_is_dark(self):
        house = read("data/house_kit/materials.json")
        layer = house["materials"][house["pieces"]["town_rock"]["base"]["material"]]["layer"]
        self.assertTrue(layer.startswith("Rock"), layer)
        light = {}
        for name in KITS.values():
            model = Model((FOLDER / f"{name}-wall.glb").read_bytes())
            tones = [model.read(part["attributes"]["COLOR_0"]) for mesh in model.doc["meshes"] for part in mesh["primitives"]]
            light[name] = np.concatenate(tones)[:, :3].mean()
        self.assertLess(light["black-rock"], light["smooth-rock"] / 4)

    def test_each_kit_names_its_rock_and_its_doorway_is_measured(self):
        kits = read("data/props/wall_kits.json")["kits"]
        openings = json.dumps(read("data/doorway_openings.json"))
        for kit, name in KITS.items():
            text = json.dumps(kits[kit])
            self.assertEqual({found.rsplit("/", 1)[-1] for found in re.findall(r"town_finish/[a-z-]+", text)}, {f"{name}-{part}" for part in PIECES})
            for part in ("gate", "leaf"):
                self.assertIn(f"town_finish/{name}-{part}", openings)

    def test_each_row_quotes_its_own_rooms_words(self):
        catalogue = Catalogue.read(str(ROOT / "data/map"))
        rows = [row for row in read("tools/place_by_hand/smooth-rock-1228.json")["rooms"] if row["fields"]["wall_kit"] in KITS]
        self.assertTrue(rows)
        for row in rows:
            room = row["room"].removeprefix("map:")
            words = " ".join(catalogue.field(room, "description").split()).lower()
            for quote in re.findall(r'"([^"]+)"', row["evidence"]):
                self.assertIn(quote.lower(), words, row["room"])

    def test_the_hand_layer_holds_every_line(self):
        rows = {row["room"].removeprefix("map:"): row["fields"] for row in read("tools/place_by_hand/smooth-rock-1228.json")["rooms"]}
        held_as = hand.stable_keys(set(rows))
        layer = read("data/overlays/layout_hand.json")["rooms"]
        for room, fields in rows.items():
            held = layer.get(held_as[room], {})
            for key, value in fields.items():
                self.assertEqual(value, held.get(key), "%s %s" % (room, key))


if __name__ == "__main__":
    unittest.main()
