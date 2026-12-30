from __future__ import annotations

import copy
import sys
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from bake.edges import kit_face  # noqa: E402
from bake.room_rules import wall_kits  # noqa: E402
from bake.room_rules.room_facts import wear  # noqa: E402


def switched(on):
    held = copy.deepcopy(wall_kits.table())
    held["retired"]["kept_as_main"]["on"] = on
    return mock.patch.object(wall_kits, "table", return_value=held)


class MoriaAsMain(unittest.TestCase):
    def test_the_switch_is_off(self):
        self.assertFalse(wall_kits.kept_as_main("Moria"))

    def test_on_it_holds_moria_and_nowhere_else(self):
        with switched(True):
            self.assertTrue(wall_kits.kept_as_main("Moria"))
            self.assertFalse(wall_kits.kept_as_main("Blue Mountains"))

    def renewal(self, area):
        w = mock.MagicMock()
        w.resolve.return_value = {}
        w.layout.house.return_value = []
        w.layout.frame_of.return_value = ""
        w.catalogue.field.side_effect = lambda rid, key, default="": area if key == "area" else default
        w.catalogue.name.return_value = "A Passage"
        with mock.patch.object(wear, "state_of", return_value=""), mock.patch.object(wear, "lender", return_value=""), \
                mock.patch.object(wear, "street_keeps", return_value=()), mock.patch.object(wear, "fitted_hall", return_value=False):
            return wear.renewal(w, "1", "1", "worked", "dwarven", "", "dwarven")[0]

    def test_a_wall_of_a_room_keeps_its_kit_only_when_on(self):
        self.assertNotEqual("dwarven", self.renewal("Moria"))
        with switched(True):
            self.assertEqual("dwarven", self.renewal("Moria"))
            self.assertNotEqual("dwarven", self.renewal("Blue Mountains"))

    def test_on_a_natural_face_gets_no_rock_kit(self):
        step = SimpleNamespace(catalogue=SimpleNamespace(field=lambda rid, key, default="": "Moria"))
        face = {"family": "natural"}
        with switched(True), mock.patch.object(kit_face, "rewear"):
            kit_face.renew(step, face, "1")
        self.assertNotIn("rock_kit", face)


if __name__ == "__main__":
    unittest.main()
