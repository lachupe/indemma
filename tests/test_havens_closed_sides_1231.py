import json
import unittest
from pathlib import Path

from bake.room_rules import wall_kits
from bake.room_rules.room_facts import presentation
from bake.room_rules.room_facts.catalogue import OFFSETS, SIDES, Catalogue
from bake.room_rules.side_records import boundary
from bake.side_plan import side_hand
from tests import test_edges_per_room as steps

ROOT = Path(__file__).resolve().parents[1]
OVERLAYS = ROOT / "data/overlays"
HAVEN = "space:the-grey-havens"
FENCES = ("119419 north", "119419 south", "119419 west", "1624 south", "1625 south|1690 north", "1635 east|17219 west",
          "1635 north|1636 south", "1640 north|1683 south", "1666 south", "1683 west", "1684 south", "1690 east", "1690 south", "1694 south",
          "1695 north", "1698 south", "1730 west", "1761 south", "1770 east", "1770 north", "1770 west")
SHORE = ("1716 east", "1717 north")
RAILINGS = ("1677 east", "1677 west", "1678 east", "1679 west", "1760 north", "1760 west", "1775 west")
LOW = ("rest:1614:north|1616:south", "rest:1614:south|1637:north", "rest:1745:north|1774:south", "rest:1747:south|1774:north")
WAYS = ("1698 west", "1760 west")


def ends(edge):
    return [tuple(end.split()) for end in edge.split("|")]


def rooms_of(edges):
    return {room for edge in edges for room, _side in ends(edge)}


class HavensClosedSides(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.catalogue = Catalogue.read(str(ROOT / "data/map"))
        cls.hand = json.loads((OVERLAYS / "layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        cls.lines = side_hand.hand_sides(str(OVERLAYS))

    def room(self, rid, cell):
        return steps.room(cell, self.catalogue.field(rid, "terrain"), words=self.catalogue.field(rid, "description"),
                          name=self.catalogue.field(rid, "name"), hand=self.hand.get(self.catalogue.keys[rid], {}))

    def side(self, rid, side, other="", way=False, door=""):
        at = SIDES.index(side)
        spec = {rid: self.room(rid, (0, 0, 0))}
        if other:
            spec[other] = self.room(other, (*OFFSETS[at][:2], 0))
        if way:
            spec[rid]["ways"][side] = other
            spec[rid]["doors"][side] = door
        step = steps.tool.step_of(steps.inputs_of(spec))
        return boundary.boundary(step, rid, at, step.land)

    def exits(self, rid):
        return {side: made for side, made in self.catalogue.exits_of(rid).items() if side in SIDES and made.get("outgoing")}

    def closed(self, edge, kind):
        (rid, side), *far = ends(edge)
        made = self.side(rid, side, far[0][0] if far else "")
        self.assertEqual((made["kind"], made["opening"], made["door"]), (kind, False, False))
        for room, direction in ends(edge):
            self.assertNotIn(direction, self.exits(room))

    def test_the_gardens_and_yards_are_closed_by_a_fence(self):
        for edge in FENCES:
            with self.subTest(edge):
                self.closed(edge, "hedge")
                self.assertIn("fence", [self.lines.get(end, ("",))[0] for end in ends(edge)])

    def test_the_pond_is_fenced_where_no_way_leads(self):
        for edge in SHORE:
            with self.subTest(edge):
                rid, side = edge.split()
                self.assertEqual(self.lines.get((rid, side), ("",))[0], "fence")
                self.assertNotIn(side, self.exits(rid))

    def test_the_shore_has_the_haven_railing(self):
        for edge in RAILINGS:
            with self.subTest(edge):
                rid, side = edge.split()
                rail = presentation.hand_rail(self.hand.get(self.catalogue.keys[rid], {}), SIDES.index(side))
                self.assertEqual(rail, "havens_rail")
                if edge not in WAYS:
                    made = self.side(rid, side)
                    self.assertNotEqual(made["kind"], "none")
                    self.assertFalse(made["opening"] or made["door"])
                    self.assertNotIn(side, self.exits(rid))

    def test_the_low_garden_walls_keep_their_height(self):
        low = wall_kits.return_row([HAVEN])["low"]
        for key in LOW:
            with self.subTest(key):
                self.assertEqual(low.get(key), 1.6)

    def test_the_ways_beside_stay_open(self):
        seen = set()
        for rid in sorted(rooms_of(FENCES + SHORE + RAILINGS)):
            for side, made in self.exits(rid).items():
                with self.subTest(rid + " " + side):
                    other = made["outgoing"][0]
                    self.assertTrue(self.side(rid, side, other, True, made.get("door_name", ""))["opening"])
                    self.assertNotIn((rid, side), self.lines)
                    seen.add(rid + " " + side)
        self.assertLessEqual(set(WAYS), seen)


if __name__ == "__main__":
    unittest.main()
