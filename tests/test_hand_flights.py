from __future__ import annotations

import json
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FACES = {0.0: "north", 90.0: "east", 180.0: "south", 270.0: "west"}


def read(path: str) -> dict:
    return json.loads((ROOT / path).read_text(encoding="utf-8"))


def leads_nowhere(hand: dict, flights: set[str], fronts: set[str]) -> list[tuple[str, str]]:
    return [(room, piece) for room, row in hand.items() for line in row.get("hand", []) for piece in line.get("pieces") or []
            if piece in flights and f"{room} {FACES.get(line.get('facing'))}" not in fronts]


class HandFlights(unittest.TestCase):
    def setUp(self):
        self.flights = {name for name, row in read("data/props/imported_pieces.json")["pieces"].items() if row.get("flight")}
        self.fronts = {row["front"] for row in read("data/overlays/found.json")["spaces"].values() if row.get("front")}

    def test_every_flight_set_by_hand_climbs_to_the_front_of_a_building(self):
        hand = read("data/overlays/readings.json")["rooms"]
        self.assertTrue(any(piece in self.flights for row in hand.values() for line in row.get("hand", []) for piece in line.get("pieces") or []))
        self.assertEqual(leads_nowhere(hand, self.flights, self.fronts), [])

    def test_a_flight_on_open_ground_or_turned_from_its_building_leads_nowhere(self):
        front = {"a south"}
        for room, facing, nowhere in (("a", 180.0, False), ("a", 0.0, True), ("a", 225.0, True), ("b", 180.0, True)):
            self.assertEqual(bool(leads_nowhere({room: {"hand": [{"pieces": ["steps"], "facing": facing}]}}, {"steps"}, front)), nowhere, (room, facing))


if __name__ == "__main__":
    unittest.main()
