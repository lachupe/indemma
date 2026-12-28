import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def function(path, name):
    text = (ROOT / path).read_text(encoding="utf-8")
    found = re.search(rf"^(?:static )?func {name}\(.*?(?=^(?:static )?func |\Z)", text, re.M | re.S)
    return found.group(0) if found else ""


class PorchLamp(unittest.TestCase):
    def test_no_lamp_is_hung_and_no_window_lit_at_a_secret_way(self):
        porch = function("src/runtime/rooms/portal_icon.gd", "attach_inhabited_porch")
        self.assertIn("if lit:\n\t\tglows.append(PropLights.attach_porch(", porch)
        self.assertIn("ModelWindows.attach(self, model_path, model_seat, record, lit)", porch)
        rule = function("src/runtime/rooms/portal_icon.gd", "lit_at_way")
        self.assertIn("KnownWays.secret_of(", rule)
        self.assertNotIn("Discovery", rule)
        kit = function("src/runtime/houses/house_kit_crown.gd", "build_portal")
        self.assertIn("panes.dark = not icon.lit_at_way(", kit)


if __name__ == "__main__":
    unittest.main()
