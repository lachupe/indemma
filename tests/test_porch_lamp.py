import json
import re
import unittest
from pathlib import Path

from tools.house_lab import forts

ROOT = Path(__file__).resolve().parent.parent


def function(path, name):
    text = (ROOT / path).read_text(encoding="utf-8")
    found = re.search(rf"^(?:static )?func {name}\(.*?(?=^(?:static )?func |\Z)", text, re.M | re.S)
    return found.group(0) if found else ""


class PorchLamp(unittest.TestCase):
    def test_no_lamp_is_hung_at_a_secret_way(self):
        porch = function("src/runtime/rooms/portal_icon.gd", "attach_inhabited_porch")
        self.assertIn("if lamp_at_way(record):\n\t\tglows.append(PropLights.attach_porch(", porch)
        rule = function("src/runtime/rooms/portal_icon.gd", "lamp_at_way")
        self.assertIn("KnownWays.secret_of(", rule)
        self.assertNotIn("Discovery", rule)

    def test_a_place_may_say_it_has_no_lamp(self):
        rule = function("src/runtime/rooms/portal_icon.gd", "lamp_at_way")
        self.assertIn("HouseKitCrown.NO_LAMP_META", rule)
        build = function("src/runtime/houses/house_kit_crown.gd", "build_portal")
        self.assertIn('icon.set_meta(NO_LAMP_META', build)
        plan = json.loads((ROOT / "data" / "house_kit" / "outer" / "forts.json").read_text(encoding="utf-8"))["spaces"]
        for space, spec in json.loads(forts.PLACES.read_text(encoding="utf-8"))["places"].items():
            self.assertEqual(plan[space].get("lamp", True), spec.get("lamp", True), space)

    def test_the_open_arch_of_the_mindon_has_no_lamp(self):
        places = json.loads(forts.PLACES.read_text(encoding="utf-8"))["places"]
        self.assertIs(places["space:inside-the-mindon"].get("lamp", True), False)


if __name__ == "__main__":
    unittest.main()
