"""FIX.2514: the sky the found layer records (data/overlays/found.json facts.sky, tools/found_gd/steps/record_sky.gd) is the whole sky rule's
answer for every room of the map: the room rules' own rule (bake/room_rules/room_facts/sky.py), asked with the rooms beside one on MMapper's
grid as the record asks it, gives the same. A record that leaves a part of the rule out roofs sunlit yards, battlements and ships' decks."""
import collections
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.inputs import sky as recorded_sky  # noqa: E402
from bake.room_rules.room_facts import sky as room_sky  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from bake.room_rules.room_facts.overlay import Overlay  # noqa: E402
from bake.shared import paths  # noqa: E402

BESIDE = ((-1, 0), (0, 1), (1, 0), (0, -1))


class OnGrid:
    """The rooms beside one on MMapper's grid, as the layout answers it (Layout.beside())."""

    def __init__(self, rooms):
        self.cells = {rid: tuple(room["coord"]) for rid, room in rooms.items()}
        self.at = collections.defaultdict(list)
        for rid, cell in self.cells.items():
            self.at[cell].append(rid)

    def beside_stamp(self):
        return 0

    def beside(self, rid, side):
        x, y, z = self.cells[rid]
        return self.at.get((x + BESIDE[side][0], y + BESIDE[side][1], z), [])


class SkyRecord(unittest.TestCase):
    def test_every_room_is_recorded_as_the_whole_rule_has_it(self):
        catalogue = Catalogue.read(paths.map_path())
        rule = room_sky.Sky(catalogue, Overlay.load(catalogue), OnGrid(catalogue.rooms))
        skies = recorded_sky.recorded()
        differ = collections.Counter()
        for rid in catalogue.rooms:
            held, asked = recorded_sky.sky_of(catalogue.keys[rid], catalogue.field(rid, "terrain"), skies), rule.sky(rid)
            if held != asked:
                differ["%s, the rule says %s" % (held, asked)] += 1
        self.assertGreater(len(catalogue.rooms), 20000)
        self.assertEqual(dict(differ), {}, "rooms by what found.json holds: refresh it (tools/found_refresh.sh)")


if __name__ == "__main__":
    unittest.main()
