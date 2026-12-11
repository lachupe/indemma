"""The client holds no closing rule (BAKE.5 S3 step 3, the user 2026-11-02: "the bake owns the closed-side decision; the client shows the
bake's answer"). Whether a side is closed is the bake's letter (heights.json `sides`, bake/side_plan/closed_sides.py); the client reads it
in CliffSide._read() and a runtime layer may change it only at SideRuntime. This lint keeps the old fallbacks (the land's face, side
facts, readings, a walked exit, growth, scree) from coming back: no source names them, and only the two files of the seam make a
CliffSide.

    python3 -m unittest tests.test_no_client_closing
"""
import glob
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "src")

# names of the deleted fallbacks; none may appear in src/ (a comment included, so the old rules are not described as live)
GONE = ("closed_by_bake", "exit_through", "fact_on_side", "fact_face_held", "hand_growth_side", "FACT_FACE_SHARE", "GROWTH_KINDS",
        "CLIFF_KINDS", "land_face", "side_fact", "partial_face", "hand_growth", "fact_not_held")
# what the decision (_read) may not look at: the land, the words, the readings, the exits
DECISION_FORBIDDEN = ("steep_part", "ground.call", "exits_of", "side_kind", "sea_cliff", "side_style", "overlay", "visible_exit",
                      '["fact"]', "LAND_STEP", "side_facts")
SEAM = ("cliff_side.gd", "side_runtime.gd")


def sources():
    for path in sorted(glob.glob(os.path.join(SRC, "**", "*.gd"), recursive=True)):
        with open(path, encoding="utf-8") as handle:
            yield os.path.relpath(path, ROOT), handle.read()


def read_body(text):
    start = text.index("static func _read(")
    end = text.index("\nstatic func ", start + 1)
    return text[start:end]


class NoClientClosing(unittest.TestCase):
    def test_deleted_fallbacks_stay_deleted(self):
        found = [f"{path}: {name}" for path, text in sources() for name in GONE if re.search(r"\b%s\b" % name, text)]
        self.assertEqual(found, [])

    def test_the_decision_reads_only_the_bake(self):
        with open(os.path.join(SRC, "runtime", "ground", "cliff_side.gd"), encoding="utf-8") as handle:
            body = read_body(handle.read())
        found = [name for name in DECISION_FORBIDDEN if name in body]
        self.assertEqual(found, [])
        self.assertIn("layout.story.side(", body)

    def test_only_the_seam_makes_a_classification(self):
        found = [path for path, text in sources() if "CliffSide.new(" in text and os.path.basename(path) not in SEAM]
        self.assertEqual(found, [])

    def test_the_lint_sees_a_fallback(self):
        # the lint itself: a body reading the land is caught
        self.assertTrue(any(name in "var x = steep_part(ground, a, b)" for name in DECISION_FORBIDDEN))


if __name__ == "__main__":
    unittest.main()
