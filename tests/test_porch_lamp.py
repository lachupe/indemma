import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def function(path, name):
    text = (ROOT / path).read_text(encoding="utf-8")
    found = re.search(rf"^(?:static )?func {name}\(.*?(?=^(?:static )?func |^class |\Z)", text, re.M | re.S)
    return found.group(0) if found else ""


class SecretWayStaysDark(unittest.TestCase):
    def test_every_builder_of_a_lamp_or_window_asks_about_the_way(self):
        for path, name, call in (
            ("src/runtime/rooms/portal_icon.gd", "attach_inhabited_porch", "SecretDark.hang("),
            ("src/runtime/rooms/map_roof.gd", "build", "darken_secret_front("),
            ("src/runtime/rooms/map_roof.gd", "darken_secret_front", "SecretDark.hang("),
            ("src/runtime/rooms/legend_house.gd", "stored_house", "darken_secret_front("),
            ("src/runtime/rooms/legend_house.gd", "wall_kit_house", "darken_secret_front("),
            ("src/runtime/rooms/legend_house.gd", "darken_secret_front", "SecretDark.hang("),
        ):
            with self.subTest(path=path, function=name):
                self.assertIn(call, function(path, name))

    def test_the_rule_is_what_the_player_has_found(self):
        hidden = function("src/runtime/rooms/secret_dark.gd", "hidden")
        self.assertIn("HouseDoor.kept_from(", hidden)
        self.assertIn(".way_unknown(", hidden)
        self.assertIn("secrets_changed.connect(", function("src/runtime/rooms/secret_dark.gd", "watch"))

    def test_a_dark_window_keeps_its_frame(self):
        shader = (ROOT / "src/runtime/world/shaders/window_glow.gdshader").read_text(encoding="utf-8")
        self.assertIn("night_glow * lit_flag * (1.0 - house_dark)", shader)


if __name__ == "__main__":
    unittest.main()
