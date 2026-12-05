# guards: tools/make_boot_splash.py src/runtime/core/logo_screen.gd
"""The boot splash is the logo screen's own picture (ADR 0209, FEAT.441): tools/make_boot_splash.py takes every number,
colour, string and font from src/runtime/core/logo_screen.gd's constants, never its own copy, and draws from them.

    python3 -m unittest tests.test_logo_screen
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import make_boot_splash  # noqa: E402

NEEDED = ("MEANING", "TITLE_TEXT", "TITLE_FONT", "MEANING_FONT", "DESIGN_W", "DESIGN_H", "TITLE_TOP", "TITLE_SIZE",
          "TITLE_SPACING", "TENGWAR_TOP", "TENGWAR_SCALE", "MEANING_TOP", "MEANING_SIZE", "BAR_TOP", "BAR_HALF",
          "BAR_HEIGHT", "DENSE", "INNER", "TITLE_COLOUR", "TEXT_COLOUR", "TRACK")


class SplashFromTheScreen(unittest.TestCase):
    def test_the_tool_reads_everything_it_draws_from_the_screen(self):
        found = make_boot_splash.screen_constants()
        self.assertEqual([name for name in NEEDED if name not in found], [])
        for name in ("TITLE_FONT", "MEANING_FONT"):
            self.assertTrue(found[name].is_file(), f"{name} names no file")
        for name in ("DENSE", "INNER", "TITLE_COLOUR", "TEXT_COLOUR", "TRACK"):
            self.assertEqual(len(found[name]), 3, name)

    def test_it_draws_a_splash_whose_edge_is_the_ground(self):
        found = make_boot_splash.screen_constants()
        image = make_boot_splash.splash(found, make_boot_splash.tinted_tengwar(found["TITLE_COLOUR"]), (320, 180))
        self.assertEqual(image.size, (320, 180))
        self.assertEqual(image.getpixel((160, 0))[:3], found["DENSE"], "the edge's middle is the boot splash's ground")


if __name__ == "__main__":
    unittest.main()
