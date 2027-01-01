from __future__ import annotations

import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PIECES = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]


class PropCalledTest(unittest.TestCase):
    def test_a_name_is_short_plain_words(self):
        for piece, row in PIECES.items():
            if "called" in row:
                self.assertRegex(row["called"], r"^[A-Z][^_\n]{1,47}$", piece)

    def test_the_pieces_laid_as_another_kind_in_fornost_say_what_they_are(self):
        for piece, words in {
            "fornost_thermal_basin": "Pool",
            "fornost_ulmo_floor": "Mosaic of Ulmo",
            "fornost_barred_opening": "Holes in the floor",
            "fornost_passage_below": "Holes in the floor",
            "fornost_oil_pot": "Oil pot",
        }.items():
            self.assertEqual(PIECES[piece].get("called"), words, piece)
        arms = [piece for piece in PIECES if piece.startswith("fornost_arnor_arms_")]
        self.assertTrue(arms)
        for piece in arms:
            family = piece.rsplit("_", 1)[1].capitalize()
            self.assertEqual(PIECES[piece].get("called"), f"Coat-of-arms of the {family} family", piece)

    def test_the_label_reads_the_name_of_the_first_piece_laid(self):
        dress = (ROOT / "src/runtime/rooms/map_props.gd").read_text(encoding="utf-8")
        self.assertRegex(dress, re.compile(r'ImportedPieces\.value\(laid\[0\], "called", ""\).*?set_meta\("tooltip", called\)', re.S))


if __name__ == "__main__":
    unittest.main()
