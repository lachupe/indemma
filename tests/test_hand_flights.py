from __future__ import annotations

import json
import math
import unittest
from pathlib import Path

from tests.hill_ground import grounds

ROOT = Path(__file__).resolve().parents[1]
MOST_OF_IT = 0.8
FACES = {0.0: "north", 90.0: "east", 180.0: "south", 270.0: "west"}


def read(path: str) -> dict:
    return json.loads((ROOT / path).read_text(encoding="utf-8"))


def climbs_a_hill(line: dict, piece: dict, ground) -> bool:
    turn, (east, north) = math.radians(line["facing"]), line["at"]
    back = [value - way * piece["depth"] for value, way in ((east, math.sin(turn)), (north, math.cos(turn)))]
    return bool(piece.get("foot_at_origin")) and ground(*back) - ground(east, north) >= MOST_OF_IT * line["height"]


def leads_nowhere(hand: dict, flights: dict[str, dict], fronts: set[str], hills: dict) -> list[tuple[str, str]]:
    return [(room, piece) for room, row in hand.items() for line in row.get("hand", []) for piece in line.get("pieces") or []
            if piece in flights and f"{room} {FACES.get(line.get('facing'))}" not in fronts
            and not (room in hills and climbs_a_hill(line, flights[piece], hills[room]))]


class HandFlights(unittest.TestCase):
    def setUp(self):
        self.flights = {name: row for name, row in read("data/props/imported_pieces.json")["pieces"].items() if row.get("flight")}
        self.fronts = {row["front"] for row in read("data/overlays/found.json")["spaces"].values() if row.get("front")}

    def test_every_flight_set_by_hand_climbs_to_the_front_of_a_building_or_up_a_hillside(self):
        hand = read("data/overlays/readings.json")["rooms"]
        self.assertTrue(any(piece in self.flights for row in hand.values() for line in row.get("hand", []) for piece in line.get("pieces") or []))
        self.assertEqual(leads_nowhere(hand, self.flights, self.fronts, grounds()), [])

    def test_a_flight_on_open_ground_or_turned_from_its_building_leads_nowhere(self):
        front = {"a south"}
        for room, facing, nowhere in (("a", 180.0, False), ("a", 0.0, True), ("a", 225.0, True), ("b", 180.0, True)):
            self.assertEqual(bool(leads_nowhere({room: {"hand": [{"pieces": ["steps"], "facing": facing}]}}, {"steps": {}}, front, {})), nowhere, (room, facing))

    def test_a_flight_on_a_hillside_climbs_where_the_ground_rises_under_it(self):
        piece = {"depth": 4.0, "foot_at_origin": True}
        slope = {"a": lambda _east, north: 0.175 * min(max(north + 4.0, 0.0), 4.0)}
        for at, facing, origin, nowhere in (((0.0, -4.0), 180.0, True, False), ((0.0, -4.0), 0.0, True, True), ((0.0, -4.0), 90.0, True, True),
                                            ((0.0, 0.0), 180.0, True, True), ((0.0, -6.0), 180.0, True, True), ((0.0, -4.0), 180.0, False, True)):
            line = {"pieces": ["steps"], "at": list(at), "facing": facing, "height": 0.75}
            found = leads_nowhere({"a": {"hand": [line]}}, {"steps": {**piece, "foot_at_origin": origin}}, set(), slope)
            self.assertEqual(bool(found), nowhere, (at, facing, origin))


if __name__ == "__main__":
    unittest.main()
