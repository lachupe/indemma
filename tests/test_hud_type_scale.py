"""The HUD's type is six named sizes, floor 10 (FEAT.235, docs/current/ui-style.md, "Type").

HudStyle names them: TINY_SIZE 10, SMALL_SIZE 11, BODY_SIZE 12, TITLE_SIZE 14, WINDOW_SIZE 16, HERO_SIZE 20. In
src/runtime/hud/ outside hud_style.gd no font size is a number: no numeric font size override, no number as the size
of HudStyle.label()/text()/help_label(), no arithmetic on a named size, no `const ..._SIZE: int = <number>` (a size a
file keeps of its own is an alias of a named one; a size in pixels is a float or is named ..._PX). Forbids the old
way across the folder; a leftover goes in EXCEPTIONS with its reason, and that list only shrinks.

    python3 -m unittest tests.test_hud_type_scale
"""
import glob
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HUD = os.path.join(ROOT, "src", "runtime", "hud")
STYLE = os.path.join(HUD, "hud_style.gd")

NUMERIC = re.compile(
    r"font_size\"\s*,\s*\d"  # add_theme_font_size_override("font_size", 12)
    r"|HudStyle\.(?:label|text|help_label)\(\s*(?:\"[^\"]*\"|[^,()]+|[^,()]*\([^()]*\))\s*,\s*\d"  # label("", 12)
    r"|(?:HudStyle\.(?:label|text|help_label)\([^()]*?,|font_size\"\s*,)\s*(?:HudStyle\.)?\w*_SIZE\s*[-+*]\s*\d"  # TITLE_SIZE + 6
    r"|\bconst\s+\w*_SIZE\s*:\s*int\s*=\s*\d"  # const NAME_SIZE: int = 15
)
SCALE = re.compile(r"^const (TINY|SMALL|BODY|TITLE|WINDOW|HERO)_SIZE: int = (\d+)$", re.M)

# path relative to src/runtime/hud -> why its numeric sizes stay; none today. The minimap's letters scale with its
# zoom and are computed, not chosen: no pattern here reaches them (decided by Fable, 2026-11-12, user asleep).
EXCEPTIONS = {}


def offenders():
    found = []
    for path in sorted(glob.glob(os.path.join(HUD, "**", "*.gd"), recursive=True)):
        if path == STYLE or os.path.relpath(path, HUD) in EXCEPTIONS:
            continue
        with open(path, encoding="utf-8") as handle:
            for number, line in enumerate(handle, 1):
                if line.strip().startswith("#"):
                    continue
                if NUMERIC.search(line):
                    found.append("%s:%d: %s" % (os.path.relpath(path, ROOT), number, line.strip()))
    return found


class HudTypeScale(unittest.TestCase):
    def test_six_named_sizes_floor_ten(self):
        with open(STYLE, encoding="utf-8") as handle:
            sizes = {name: int(value) for name, value in SCALE.findall(handle.read())}
        self.assertEqual(sorted(sizes), sorted(["TINY", "SMALL", "BODY", "TITLE", "WINDOW", "HERO"]),
                         "HudStyle names the six sizes")
        self.assertGreaterEqual(min(sizes.values()), 10, "nothing under 10")

    def test_no_numeric_font_size_in_the_hud(self):
        self.assertEqual(offenders(), [], "a font size in src/runtime/hud/ is one of HudStyle's named sizes (FEAT.235)")


if __name__ == "__main__":
    unittest.main()
