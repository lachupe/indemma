from __future__ import annotations

import json
import os
import unittest

from PIL import Image

from tools.house_lab import small_blocks
from tools.house_lab.small_form import SHADOW, _lifted, _normal, small_form

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KIT = os.path.join(ROOT, "data", "house_kit")


def read(name):
    with open(os.path.join(KIT, name), encoding="utf-8") as handle:
        return json.load(handle)


def drawn(form):
    return sorted(json.dumps([form["paints"][face[0]], face[1:]]) for face in form["faces"]), sorted(map(json.dumps, form["panes"]))


def linear(value):
    return value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4


class SmallFormTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.crowns = read("bree_crowns.json")["crowns"]

    def test_the_small_form_is_the_streets_own_rows(self):
        for anchor, crown in self.crowns.items():
            self.assertEqual(drawn(crown["small"]), drawn(small_form(crown["miniature_ground"] + crown["placements"], small_blocks.rects_of(crown))),
                             f"{anchor}: older than its rows, run python3 -m tools.house_lab.bree_crowns")

    def test_the_small_form_paints_only_with_the_houses_paints(self):
        for anchor, crown in self.crowns.items():
            rows = crown["miniature_ground"] + crown["placements"]
            own = {(row["material"], _lifted(row["material"], row.get("colour", ""))) for row in rows} | {("oak", "3b2a1e"), SHADOW}
            self.assertLessEqual({tuple(paint) for paint in crown["small"]["paints"]}, own, anchor)

    def test_every_house_has_walls_and_a_roof_seen_from_outside(self):
        for anchor, crown in self.crowns.items():
            faces = [[face[i:i + 3] for i in range(1, len(face), 3)] for face in crown["small"]["faces"]]
            self.assertTrue(faces, anchor)
            facing = [_normal(face) for face in faces]
            self.assertGreaterEqual(len({(round(n[0]), round(n[2])) for n in facing if abs(n[1]) < 0.5} - {(0, 0)}), 2, anchor)
            self.assertTrue(any(n[1] > 0.2 for n in facing), anchor)

    def test_a_beam_in_pieces_is_one_face_and_a_gap_splits_it(self):
        def beam(x, colour="222222"):
            return {"key": str(x), "part": "mid_rail", "shape": "box", "role": "frame", "origin": [x, 3, 8], "size": [2, 0.2, 0.2],
                    "yaw": 0, "material": "timber", "colour": colour}
        self.assertEqual(len(small_form([beam(0), beam(2)])["faces"]), 1)
        self.assertEqual(len(small_form([beam(0), beam(6)])["faces"]), 2)
        self.assertEqual(len(small_form([beam(0), beam(2, "ffffff")])["faces"]), 2)

    def test_the_materials_name_their_pictures_own_mean(self):
        doc = read("materials.json")
        pack = doc["pack"]
        with Image.open(os.path.join(ROOT, pack["folder"], pack["albedo"])) as picture:
            image = picture.convert("RGB")
        size, columns = pack["size"], pack["columns"]
        for at, layer in enumerate(doc["layers"]):
            left, top = at % columns * size, at // columns * size
            tile = image.crop((left, top, left + size, top + size))
            counts = tile.histogram()
            for channel in range(3):
                band = counts[channel * 256:channel * 256 + 256]
                mean = sum(linear(i / 255) * n for i, n in enumerate(band)) / sum(band)
                told = linear(int(layer["mean"][channel * 2:channel * 2 + 2], 16) / 255)
                self.assertAlmostEqual(mean, told, delta=0.01, msg=layer["id"])


if __name__ == "__main__":
    unittest.main()
