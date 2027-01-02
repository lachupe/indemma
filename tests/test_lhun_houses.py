"""The White Swan and the fisher's house on separate streets of the Lhun village."""
import json
import unittest

from tools.house_lab import whole_floors, whole_houses, whole_plan

SHOP, HOME = "110609", "110610"


class LhunHouses(unittest.TestCase):
    def plan(self, room):
        owners = [row for row in whole_houses.stored() if room in row["rooms"]]
        self.assertEqual(len(owners), 1)
        return whole_houses.plan_of(owners[0])

    def test_one_house_and_one_street_door_under_each_village_roof(self):
        with open(whole_floors.OUT) as source:
            floors = json.load(source)
        for room, side, support in ((SHOP, "west", "stem"), (HOME, "south", "post")):
            with self.subTest(room=room):
                plan = self.plan(room)
                key = whole_plan.forms()[room]["key"]
                owners = [row for row in whole_plan.shared() if key in row["rooms"]]
                self.assertEqual(len(owners), 1)
                self.assertEqual(owners[0]["rooms"], [key])
                self.assertEqual(owners[0]["replaces"], "elven_roof")
                self.assertEqual(floors[room], "planks")
                faces = plan["frames"][whole_plan.ROOM]
                self.assertEqual([name for name, face in faces.items() if face["way"]], [side])
                keys = {row["key"] for row in plan["miniature_ground"]}
                for hand in ("left", "right"):
                    self.assertIn(f"{side}/entrance/{support}-{hand}", keys)

    def test_display_pane_and_garden_window_differ_from_the_front_pair(self):
        def panes(room):
            return [(row["key"].split("/")[0], row) for row in self.plan(room)["miniature_ground"]
                    if row["part"] == "blind_glass"]

        shop, home = panes(SHOP), panes(HOME)
        self.assertEqual([side for side, _ in shop], ["west"])
        self.assertCountEqual([side for side, _ in home], ["south", "south", "north"])
        front = [pane for side, pane in home if side == "south"]
        rear = next(pane for side, pane in home if side == "north")
        self.assertLess(front[0]["origin"][0] * front[1]["origin"][0], 0)
        for pane in front:
            self.assertLess(rear["size"][0], pane["size"][0])
            self.assertLess(rear["size"][1], pane["size"][1])
            self.assertGreater(shop[0][1]["size"][0], pane["size"][0])
