"""BAKE.5 P1/P3: the plate rim's easing (a bearing's radius from the bake's published rim, surface.json plates `rim`) has one owner in the client,
PlateRim.radius_toward() (src/shared/map/height/plate_rim.gd, map layer: GroundHeight may not reach RoomGround). A second copy (the lerp of two neighbouring radii by the bearing's turns, as ground_height.gd once held
inline) cannot return; the ratchet is 0 outside src/shared/map/height/plate_rim.gd."""
import glob
import os
import re
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OWNER = os.path.join("src", "shared", "map", "height", "plate_rim.gd")
# lerpf(radii[first], radii[(first + 1) % 8], ...): a lerp whose ends are an array's index and the next one round eight
EASING = re.compile(r"lerpf?\([^\n]*\[[^\]\n]+\]\)*\s*,\s*[^\n,]*\[[^\]\n]*\+\s*1\s*\)?\s*%\s*(?:8|count)\s*\]")
# the bearing in eighths of a turn: / (TAU / count)
TURNS = re.compile(r"/\s*\(\s*TAU\s*/\s*(?:8(?:\.0)?|count|float\(count\))\s*\)")


def sources():
    for path in glob.glob(os.path.join(ROOT, "**", "*.gd"), recursive=True):
        rel = os.path.relpath(path, ROOT)
        if rel.startswith((".claude", "addons", ".godot")):
            continue
        with open(path, encoding="utf-8") as handle:
            yield rel, handle.read()


class RimEasingOwner(unittest.TestCase):
    def test_the_owner_eases_and_the_users_call_it(self):
        with open(os.path.join(ROOT, OWNER), encoding="utf-8") as handle:
            owner = handle.read()
        self.assertIn("static func radius_toward(", owner)
        self.assertRegex(owner, EASING)
        for name in (("shared", "map", "height", "room_ground.gd"), ("shared", "map", "height", "ground_height.gd")):
            with open(os.path.join(ROOT, "src", *name), encoding="utf-8") as handle:
                self.assertIn("PlateRim.radius_toward(", handle.read(), name[-1])

    def test_no_other_file_eases_eight_radii(self):
        for rel, text in sources():
            if rel == OWNER:
                continue
            self.assertIsNone(EASING.search(text), "%s eases eight radii itself: call PlateRim.radius_toward()" % rel)
            self.assertIsNone(TURNS.search(text), "%s turns a bearing into eighths itself: call PlateRim.radius_toward()" % rel)

    def test_no_client_reads_the_old_eight_radii(self):
        # P3: surface.json has no plate `r`; the client reads `rim` only
        for rel, text in sources():
            if rel.startswith(tuple(os.path.join("src", *top, "ground") for top in ((), ("shared",), ("runtime",)))):
                self.assertNotRegex(text, r'\)\.has\("r"\)|\)\["r"\] as Array', "%s reads a plate's old `r`" % rel)


if __name__ == "__main__":
    unittest.main()
