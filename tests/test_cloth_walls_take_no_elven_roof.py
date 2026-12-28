# reads: world
import gzip
import json
import types
import unittest
from pathlib import Path

from tools.house_lab import elven_roofs

ROOT = Path(__file__).resolve().parents[1]
EDGES = ROOT / "data" / "world" / "edges.json.gz"
CLOTH = ("canvas", "leather")


class ClothWallsTakeNoElvenRoof(unittest.TestCase):
    def test_only_a_room_of_built_walls_is_given_a_roof(self):
        walls = {"1": "canvas", "2": "leather", "3": "timber", "4": ""}
        clusters = {room: {"roof": {"culture_around": "elven"}, "rooms": [room], "capped": [False]} for room in walls}
        world = types.SimpleNamespace(clusters=clusters, rooms={room: {"wall_look": look} for room, look in walls.items()},
                                      words=lambda _room: ("", ""))
        self.assertEqual(sorted(elven_roofs.roofed_rooms(world, dict.fromkeys(walls))), ["3", "4"])

    def test_no_cloth_room_of_a_planned_place_has_an_elven_roof(self):
        import house_drawers

        world = house_drawers.Baked()
        with gzip.open(EDGES, "rt", encoding="utf-8") as handle:
            frames = json.load(handle)["frames"]
        looks = elven_roofs.read(elven_roofs.LOOKS_PATH)
        written = elven_roofs.read(elven_roofs.OUT_PATH)
        for place in looks["places"]:
            rows = frames[place]["rooms"]
            cloth = {room for room in rows if world.rooms.get(room, {}).get("wall_look") in CLOTH}
            with self.subTest(place=place):
                self.assertEqual(cloth & elven_roofs.roofed_rooms(world, rows).keys(), set())
                self.assertEqual(cloth & (written["roofs"].keys() | written["homes"].keys()), set())


if __name__ == "__main__":
    unittest.main()
