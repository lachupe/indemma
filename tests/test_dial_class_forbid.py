"""One placer gives every standing piece its dial class and rank (FEAT.306 step B; principle 1). Forbidden across src/ outside
src/shared/rooms/piece_placer.gd (ratchet 0):

  - naming a standing piece's class: DistanceDial.TREE, UNDERGROWTH, STONE, ROCK, PIECE, COUNTED or LANDMARK, or building its custom data with
    DistanceDial.custom() (PiecePlacer.class_of(), own_class(), row_custom(), tree_custom(), landmark_of());
  - a rank loop of its own: DistanceDial.count_far(), most_extra() or peak() read to lay extra ranks (PiecePlacer.extra_ranks());
  - a spacing crowd of its own (class Crowd: PiecePlacer.Crowd).

A kind's numbers are its data row (FEAT.306 step 3, data/render/piece_kinds.json, PiecePlacer.kind_row()): no source in src/ names a
cover class as a kind's (`"class": "cover_..."` or `"class": PiecePlacer.RANK` and the like), and the ground cover's planner and drawer keep
no table of pieces nor a field piece's step, ridges or jitter of their own (const PIECES, STALK_, STUBBLE_, STOOK_, HAYCOCK_, BED_, VINE_,
ORCHARD_ ...).

One amount scale (FEAT.306 step 2b): how much the words say there is (counted, few, many, littered ...) is data/render/piece_kinds.json's
`amounts`, read through PiecePlacer (amount(), of_words(), pieces()) by the ground cover and the props alike: no source in src/ outside
the placer keeps an amount table of its own (const AMOUNTS, a MANY_/COVERS_ or FEW_/LITTERED_ LEAST/MOST number, a SCALE_MOST) or reads an `amounts`
block, and distance_dial.json's cover block has none.

Exempt: distance_dial.gd (the dial itself: the classes, the shader's CPU twins) and side_dial.gd (a side's pieces are LINE pieces
standing where the bake put them, not standing pieces: FEAT.296, outside FEAT.306).

    python3 -m unittest tests.test_dial_class_forbid
"""
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PLACER = "src/shared/rooms/piece_placer.gd"
EXEMPT = {PLACER, "src/shared/rooms/distance_dial.gd", "src/runtime/world/side_dial.gd"}
FORBIDDEN = {
    "a standing piece's class named": re.compile(r"\bDistanceDial\.(TREE|UNDERGROWTH|STONE|ROCK|PIECE|COUNTED|LANDMARK)\b|\bDistanceDial\.custom\("),
    "a rank loop of its own": re.compile(r"\bDistanceDial\.(count_far|most_extra|peak)\("),
    "a spacing crowd of its own": re.compile(r"^\s*class\s+Crowd\b"),
    "a kind's class in code, not its data row": re.compile(r'"class"\s*:\s*("cover_|PiecePlacer\.(RANK|FLAT|HEIGHT|SIZE|COUNT|GRASS)\b)'),
}
COVER = ("src/runtime/world/cover_plan.gd", "src/runtime/world/cover_clutter.gd", "src/runtime/world/cover_settle.gd")
AMOUNT_TABLE = re.compile(r"^\s*const\s+(AMOUNTS|SCALE_MOST|(MANY|COVERS)_\w+|(FEW|LITTERED)_(LEAST|MOST|TURN|FACTOR))\b|\"amounts\"")
COVER_NUMBERS = re.compile(r"^\s*const\s+(PIECES|(STALK|STUBBLE|STOOK|HAYCOCK|BED|VINE|VINE_LEAF|ORCHARD|APPLE|CROP|FALLOW)_\w*)\b")


class OnePlacerAssignsClasses(unittest.TestCase):
    def test_no_class_or_rank_outside_the_placer(self):
        found = []
        for base, _dirs, files in os.walk(os.path.join(ROOT, "src")):
            for name in files:
                if not name.endswith(".gd"):
                    continue
                path = os.path.join(base, name)
                rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
                if rel in EXEMPT:
                    continue
                with open(path, encoding="utf-8") as handle:
                    for number, line in enumerate(handle, 1):
                        code = line.split("#", 1)[0]
                        for why, pattern in FORBIDDEN.items():
                            if pattern.search(code):
                                found.append("%s:%d %s" % (rel, number, why))
        self.assertEqual(found, [], "PiecePlacer is the one source of a standing piece's dial class and rank")

    def test_cover_kinds_keep_no_numbers_in_code(self):
        found = []
        for rel in COVER:
            with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
                for number, line in enumerate(handle, 1):
                    if COVER_NUMBERS.search(line.split("#", 1)[0]):
                        found.append("%s:%d" % (rel, number))
        self.assertEqual(found, [], "a cover kind's numbers are its row in data/render/piece_kinds.json")

    def test_one_amount_scale(self):
        import json
        found = []
        for base, _dirs, files in os.walk(os.path.join(ROOT, "src")):
            for name in files:
                rel = os.path.relpath(os.path.join(base, name), ROOT).replace(os.sep, "/")
                if not name.endswith(".gd") or rel == PLACER:
                    continue
                with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
                    for number, line in enumerate(handle, 1):
                        if AMOUNT_TABLE.search(line.split("#", 1)[0]):
                            found.append("%s:%d" % (rel, number))
        self.assertEqual(found, [], "an amount's numbers are piece_kinds.json's `amounts`, read through PiecePlacer")
        with open(os.path.join(ROOT, "data", "render", "distance_dial.json"), encoding="utf-8") as handle:
            self.assertNotIn("amounts", json.load(handle)["cover"])
        with open(os.path.join(ROOT, "data", "render", "piece_kinds.json"), encoding="utf-8") as handle:
            classes = json.load(handle)["amounts"]["classes"]
        self.assertEqual(set(classes), {"counted", "few", "patches", "whole", "many", "littered"})

    def test_every_cover_kind_has_a_row_and_a_class(self):
        import json
        with open(os.path.join(ROOT, "data", "render", "piece_kinds.json"), encoding="utf-8") as handle:
            kinds = json.load(handle)["cover"]["kinds"]
        with open(os.path.join(ROOT, "data", "render", "distance_dial.json"), encoding="utf-8") as handle:
            classes = set(json.load(handle)["cover"]["classes"]) | {"cover_counted"}
        self.assertTrue(kinds)
        for name, row in kinds.items():
            self.assertIn(row.get("class"), classes, name)


if __name__ == "__main__":
    unittest.main()
