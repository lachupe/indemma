import unittest

from tools.house_lab import porch_lanterns as lanterns

PLAN = {"door_side": "south", "door_foot": [0.0, 0.0, 3.0]}


def part(name, key, at, size, **more):
    return {"shape": "box", "part": name, "key": key, "origin": list(at), "size": list(size), **more}


def front(left=3.0, right=3.0, name="wall"):
    rows = [part("door_leaf", "door/leaf", (0.0, 1.0, 3.0), (1.0, 2.0, 0.08), pivot=[-0.5, 0.0, 3.0]),
            part(name, "over", (0.0, 2.7, 3.0), (1.2, 1.2, 0.2))]
    if left:
        rows.append(part(name, "left", (-0.6 - left / 2, 1.65, 3.0), (left, 3.3, 0.2)))
    if right:
        rows.append(part(name, "right", (0.6 + right / 2, 1.65, 3.0), (right, 3.3, 0.2)))
    return rows


def spot(rows):
    return lanterns.spot_on(lanterns.wall_of(PLAN, rows))


class PorchLanternSpot(unittest.TestCase):
    def test_it_hangs_on_the_wall_at_head_height_away_from_the_hinge(self):
        found = spot(front())
        self.assertEqual(found.wall, "right")
        self.assertAlmostEqual(found.up, lanterns.HEIGHT)
        self.assertAlmostEqual(found.out, 0.1, delta=0.02)
        self.assertGreater(found.along - lanterns.lantern().wide, 0.5)

    def test_it_takes_the_other_side_where_one_gives_no_wall(self):
        self.assertEqual(spot(front(right=0.0)).wall, "left")
        self.assertEqual(spot(front(left=0.0)).wall, "right")

    def test_a_window_and_an_eave_send_it_elsewhere(self):
        window = part("window", "window", (1.9, 1.7, 3.08), (2.4, 1.0, 0.1))
        self.assertEqual(spot([*front(), window]).wall, "left")
        eave = part("thatch", "eave", (1.9, 1.9, 3.3), (2.6, 0.4, 0.8))
        self.assertEqual(spot([*front(), eave]).wall, "left")

    def test_no_wall_means_no_lantern(self):
        self.assertIsNone(spot(front(0.0, 0.0)))
        self.assertIsNone(spot(front(0.1, 0.1)))
        self.assertIsNone(spot(front(name="thatch")))

    def test_a_door_post_does_not_carry_it(self):
        rows = [{**row, "key": f"jamb/{row['key']}"} if row["part"] == "wall" else row for row in front()]
        self.assertIsNone(spot(rows))

    def test_the_hung_place_turns_with_the_door(self):
        found = spot(front())
        south = lanterns.hung(PLAN, found)["at"]
        north = lanterns.hung({"door_side": "north", "door_foot": [0.0, 0.0, -3.0]}, found)["at"]
        self.assertAlmostEqual(south[0], -north[0])
        self.assertAlmostEqual(south[2], -north[2])
        self.assertGreater(south[2], 3.1)


class StoredLanterns(unittest.TestCase):
    def test_the_stored_places_are_what_the_houses_give(self):
        self.assertEqual(lanterns.read(lanterns.OUT), lanterns.built())

    def test_a_house_without_a_lamp_holds_no_lantern(self):
        for space in lanterns.read(lanterns.OUT)["spaces"]:
            self.assertIn(space, lanterns.plans())


if __name__ == "__main__":
    unittest.main()
