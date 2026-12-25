"""MAPEDIT.1532: the road, the bridge and the approach in Bree meet on one line. The bake's own way_crossing() (bake/room_rules/side_records/geometry.py) is
asked for each way between the three rooms, on the rectangles of the hand rows, and the room's road leaves that side the offset RoomSpots.toward_at gives.

    python3 -m unittest tests.test_bridge_road_line
"""
import json
import unittest

from bake.room_rules.side_records import geometry

LAYOUT = "data/overlays/layout_hand.json"
ROOMS = {"117067": "mume:15795121", "117068": "mume:442926", "120214": "mume:3473277"}
LISTS = {"117067": [[], ["117068"], [], []], "117068": [[], ["120214"], [], ["117067"]], "120214": [[], [], [], ["117068"]]}


class Layout:
    def __init__(self, rooms):
        self.rows = {}
        for name, key in ROOMS.items():
            at, cells = rooms[key]["local"]["at"], rooms[key]["size"]["cells"]
            self.rows[name] = {"centre": (at[0], at[1]), "size": (cells[0], cells[1])}

    def of(self, rid):
        return self.rows[rid]

    def scale_of(self, rid):
        return 1.0

    def storey_of(self, rid):
        return 0

    def frame_of(self, rid):
        return "space:bree"


class Catalogue:
    def field(self, rid, name):
        return ""

    def exits_of(self, rid):
        return {}


class World:
    def __init__(self, rooms):
        self.layout = Layout(rooms)
        self.catalogue = Catalogue()


def metres_from_middle(w, rid, side, crossing):
    span = geometry.side_span(geometry.piece_rect(w.layout, rid), side)
    return (float(crossing) - float(span[0])) / (float(span[1]) - float(span[0])) * 16.0 - 8.0


class BridgeRoadLine(unittest.TestCase):
    def setUp(self):
        with open(LAYOUT) as fh:
            self.w = World(json.load(fh)["rooms"])

    def crossing(self, a, b, side):
        found = geometry.way_crossing(self.w, a, b, LISTS[a])
        self.assertIsNotNone(found, f"{a} to {b}")
        return found[0] if side % 2 == 1 else found[1]

    def test_all_three_ways_cross_on_one_line(self):
        crossings = [self.crossing("117067", "117068", 1), self.crossing("117068", "117067", 3), self.crossing("117068", "120214", 1),
                     self.crossing("120214", "117068", 3)]
        self.assertAlmostEqual(max(crossings), min(crossings), places=4, msg=str(crossings))

    def test_that_line_is_the_bridges_and_the_roads_middle(self):
        deck = geometry.piece_rect(self.w.layout, "117068")
        road = geometry.piece_rect(self.w.layout, "117067")
        axis = float(deck[0]) + float(deck[2]) / 2
        self.assertAlmostEqual(float(road[0]) + float(road[2]) / 2, axis, places=4)
        self.assertAlmostEqual(self.crossing("117068", "120214", 1), axis, places=4)

    def test_the_road_of_the_narrow_rooms_leaves_their_middle(self):
        for a, b, side in (("117067", "117068", 1), ("117068", "117067", 3), ("117068", "120214", 1)):
            metres = metres_from_middle(self.w, a, side, self.crossing(a, b, side))
            self.assertAlmostEqual(metres, 0.0, places=3, msg=a)

    def test_the_approach_meets_it_east_of_its_middle(self):
        rect = geometry.piece_rect(self.w.layout, "120214")
        metres = metres_from_middle(self.w, "120214", 3, self.crossing("120214", "117068", 3))
        self.assertAlmostEqual(metres, (self.crossing("117068", "120214", 1) - (float(rect[0]) + float(rect[2]) / 2)) / float(rect[2]) * 16.0, places=3)
        self.assertGreater(metres, 5.0)


if __name__ == "__main__":
    unittest.main()
