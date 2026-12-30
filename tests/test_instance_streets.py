# tier: unit
from __future__ import annotations

import sys
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from bake.layout_py import map_buildings  # noqa: E402


def town(road_rooms: int, spurs: dict[str, list[str]]) -> dict[str, list[str]]:
    exits = {"road%d" % at: [] for at in range(road_rooms)}
    for at in range(1, road_rooms):
        exits["road%d" % (at - 1)].append("road%d" % at)
        exits["road%d" % at].append("road%d" % (at - 1))
    for room, targets in spurs.items():
        exits.setdefault(room, [])
        for target in targets:
            exits[room].append(target)
            exits[target].append(room)
    return exits


class StreetsInsideAnInstance(unittest.TestCase):
    def lidded(self, exits: dict[str, list[str]], inside: bool = True) -> list[str]:
        layout = SimpleNamespace(rooms={room: {"exits": {target: target for target in targets}} for room, targets in exits.items()})
        made = map_buildings.MapBuildings.__new__(map_buildings.MapBuildings)
        made.w, made.layout, made.street = SimpleNamespace(catalogue=SimpleNamespace(drawn=lambda room: True)), layout, {}
        made.housed = lambda room: True
        made.open_way = lambda room: room.startswith("road")
        made.joined = lambda room: []
        for name, value in ((("ml", "inside_instance"), lambda _layout, _room: inside), (("ml", "space_of"), lambda _layout, _room: "space:keep"),
                            (("exit_rule", "of_room"), lambda rooms, room, direction: [rooms[room]["exits"][direction]]),
                            (("rule_settings", "of"), lambda _layout: SimpleNamespace(house_max_rooms=4))):
            patched = mock.patch.object(getattr(map_buildings, name[0]), name[1], value)
            patched.start()
            self.addCleanup(patched.stop)
        return sorted(room for room in exits if not made.on_street(room))

    def test_a_long_street_has_no_lid_and_the_halls_off_it_keep_theirs(self):
        exits = town(6, {"hall": ["road0"], "passage": ["hall"]})
        self.assertEqual(self.lidded(exits), ["hall", "passage"])

    def test_a_gate_opening_onto_two_stretches_of_the_street_is_street(self):
        exits = town(6, {"gate": ["road0", "road5"], "hall": ["gate"]})
        self.assertEqual(self.lidded(exits), ["hall"])

    def test_a_few_covered_ways_in_a_building_keep_their_lid(self):
        exits = town(2, {"hall": ["road0"], "cell": ["hall"], "store": ["hall"], "loft": ["hall"]})
        self.assertEqual(self.lidded(exits), sorted(exits))

    def test_outside_an_instance_the_building_flood_decides(self):
        exits = town(6, {})
        self.assertEqual(self.lidded(exits, inside=False), sorted(exits))


if __name__ == "__main__":
    unittest.main()
