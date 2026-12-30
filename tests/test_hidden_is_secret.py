"""A way the map flags hidden is a secret until found, with a door or without one (FIX.2143)."""
import unittest

from bake.room_rules.room_facts.catalogue import Catalogue
from bake.room_rules.room_facts.presentation import secret_door
from bake.shared import mapxml
from bake.verification import world_rules


class HiddenIsSecret(unittest.TestCase):
    def test_no_exit_of_the_map_flagged_hidden_is_without_secret(self):
        catalogue = Catalogue.read(mapxml.default_map())
        flagged = [(rid, direction, entry) for rid, room in catalogue.rooms.items() for direction, entry in room["exits"].items()
                   if "HIDDEN" in entry.get("door_flags", ())]
        self.assertTrue(flagged)
        self.assertEqual(sum(not secret_door(entry) for _rid, _direction, entry in flagged), 0)

    def test_an_edge_flagged_hidden_and_not_secret_is_a_fault(self):
        for discovery, faults in (({"hidden": True, "secret": False}, ["edge"]), ({"hidden": True, "secret": True}, []),
                                  ({"hidden": False, "secret": False}, []), ({}, [])):
            with self.subTest(discovery=discovery):
                self.assertEqual(world_rules.open_hidden_faults("edge", [{"discovery": discovery}]), faults)


if __name__ == "__main__":
    unittest.main()
