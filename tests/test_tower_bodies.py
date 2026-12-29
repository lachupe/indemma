# tier: fast
# guards: tools/house_lab/tower_bodies.py data/house_kit/tower_bodies.json
import json
import unittest

from tools.house_lab import tower_bodies as towers

LEVEL = towers.LEVEL_HEIGHT


def room(rid, name, z, x=0, y=0, **fields):
    return towers.Room(id=str(rid), name=name, cell=(x, y, z), frame="f", **fields)


def laid(*rooms):
    return {(r.frame, *r.cell): r for r in rooms}


def parts(entry):
    return [row["part"] for row in entry.get("placements", [])]


def foot(entry):
    return min(row["origin"][1] - row["size"][1] / 2 for row in entry["placements"])


class TowerRule(unittest.TestCase):
    def test_an_upper_tower_room_stands_on_walls_from_the_ground(self):
        made, refused = towers.plans(laid(room(1, "Castle Yard", 0), room(2, "In the Tower over the Yard", 2, roofed=True)))
        self.assertEqual(refused, {})
        self.assertEqual(sorted(made), ["2"])
        self.assertAlmostEqual(foot(made["2"]), -2 * LEVEL - towers.DEEP, places=2)
        self.assertIn("tower_roof", parts(made["2"]))
        self.assertIn("tower_merlon", parts(made["2"]))
        self.assertIn("tower_slit", parts(made["2"]))
        self.assertNotIn("clear_ceiling", made["2"])

    def test_a_visible_way_is_left_open(self):
        shut = towers.plans(laid(room(2, "A Tower Room", 1, roofed=True)))[0]["2"]
        open_ = towers.plans(laid(room(2, "A Tower Room", 1, roofed=True, ways=frozenset({"north"}))))[0]["2"]
        floor = 0.0

        def across(entry):
            return [row for row in entry["placements"] if row["part"] == "tower_wall" and row["origin"][2] < -towers.HALF / 2
                    and row["origin"][1] - row["size"][1] / 2 < floor + 1.0 < row["origin"][1] + row["size"][1] / 2
                    and abs(row["origin"][0]) - row["size"][0] / 2 < 0.0]

        self.assertTrue(across(shut))
        self.assertEqual(across(open_), [])

    def test_an_open_top_gets_a_parapet_only_when_the_words_say_so(self):
        plain = towers.plans(laid(room(2, "A Tower", 1)))[0]["2"]
        roof = towers.plans(laid(room(2, "The Top of the Tower", 1)))[0]["2"]
        self.assertNotIn("tower_parapet", parts(plain))
        self.assertIn("tower_parapet", parts(roof))
        self.assertNotIn("tower_roof", parts(roof))
        self.assertTrue(roof["clear_ceiling"])

    def test_words_that_are_no_tower_make_none(self):
        for name in ("A Path near the Tower", "The Toppled Tower", "A Kitchen"):
            self.assertEqual(towers.plans(laid(room(2, name, 1, roofed=True))), ({}, {}), name)

    def test_what_is_left_out_says_why(self):
        for why, fields in (("tree or platform", {"tree": True}), ("cave or rock", {"cave": True}),
                            ("already has a body", {"bodied": True}), ("Moria or Rivendell", {"area": "Moria"}),
                            ("stands on posts", {"text": "The tower stands on posts."}), ("rooms off their cells", {"straight": False})):
            made, refused = towers.plans(laid(room(2, "A Watchtower", 1, **fields)))
            self.assertEqual((made, list(refused.values())), ({}, [why]))
        made, refused = towers.plans(laid(room(2, "On the Tower Wall", 1, ways=frozenset({"east"}))))
        self.assertEqual((made, list(refused.values())), ({}, ["a wall top"]))
        made, refused = towers.plans(laid(room(12969, "A Watchtower", 1)))
        self.assertEqual((made, list(refused.values())), ({}, ["has its own closed outside"]))

    def test_a_tower_without_a_foot_stands_on_the_house_beside_it(self):
        house = room(1, "A Storeroom", 0, x=1, roofed=True, key="1")
        made, _ = towers.plans(laid(house, room(2, "A Tower Room", 1, roofed=True)))
        rows = made["1"]["annex"]
        self.assertEqual(made["1"]["rooms"], ["1"])
        self.assertTrue(all(row["origin"][0] < 0.0 for row in rows if row["part"] == "tower_wall"))
        self.assertAlmostEqual(min(row["origin"][1] - row["size"][1] / 2 for row in rows), -towers.DEEP, places=2)


class TowerTable(unittest.TestCase):
    def setUp(self):
        self.table = json.loads(towers.TABLE_PATH.read_text(encoding="utf-8"))["crowns"]

    def test_every_storey_is_boxes_inside_the_small_structure_cap(self):
        for anchor, entry in self.table.items():
            rows = entry.get("placements", []) + entry.get("annex", [])
            self.assertTrue(rows, anchor)
            self.assertLessEqual(towers.triangles(rows), 6000, anchor)
            for row in rows:
                self.assertEqual((row["shape"], row["part"].startswith("tower_"), min(row["size"]) > 0.0), ("box", True, True), anchor)

    def test_an_open_lid_stays_over_its_own_player_and_a_capped_one_lifts(self):
        for anchor, entry in self.table.items():
            if entry.get("placements"):
                self.assertEqual(entry.get("clear_ceiling", False), "tower_roof" not in parts(entry), anchor)


if __name__ == "__main__":
    unittest.main()
