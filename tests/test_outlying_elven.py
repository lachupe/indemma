from types import SimpleNamespace
import unittest

from tools.house_lab import elven_roofs


class OutlyingElven(unittest.TestCase):
    def test_a_kept_arch_preserves_the_whole_building_but_not_its_neighbour(self):
        names = elven_roofs.Names({"1": "arch", "2": "passage", "3": "house"})
        rows = dict.fromkeys(names.stable)
        world = SimpleNamespace(
            clusters={rooms[0]: {"rooms": rooms, "roof": {"culture_around": "elven"}, "capped": [False] * len(rooms)}
                      for rooms in (["1", "2"], ["3"])},
            rooms={}, words=lambda room: ("", ""))
        held = elven_roofs.buildings_in(world, rows, {"keep": ["passage"]}, names)
        self.assertEqual(set(held), {"3"})
        self.assertEqual(set(elven_roofs.buildings_in(world, rows, {}, names)), set(rows))

    def test_shared_ornament_does_not_change_the_covering_or_other_places(self):
        looks = elven_roofs.read(elven_roofs.LOOKS_PATH)
        for place, choices in looks["places"].items():
            if "ornament_of" in choices:
                with self.subTest(place=place):
                    source = looks["places"][choices["ornament_of"]]
                    self.assertIn("ornament", source)
                    fitted = elven_roofs.looks_for(looks, choices)
                    self.assertEqual(fitted, elven_roofs.looks_for(looks, source))
                    for key, look in looks["looks"].items():
                        self.assertEqual(look["covering"], fitted["looks"][key]["covering"])


class FittedElven(unittest.TestCase):
    def test_curved_gables_seat_on_the_walls_and_use_one_covering(self):
        from tools.house_lab import plain_houses
        from bake.room_rules.side_records import kit_house

        for path in plain_houses.OUT.glob("*.json"):
            design = kit_house.Design.read(path.stem)
            finish = kit_house.kinds()["walls"][design.wall].get("elven")
            if not finish:
                continue
            with self.subTest(design=path.stem):
                rows = elven_roofs.read(path)["placements"]
                self.assertEqual(len(rows), len({row["key"] for row in rows}))
                self.assertTrue(any(row["part"].startswith("crest_") for row in rows))
                self.assertFalse(any(row["part"] == "bargeboard" for row in rows))
                covers = {row["material"] for row in rows if row["part"] == "roof_plane"}
                self.assertEqual(len(covers), 1)
                high = max(at[1] for row in rows if row["part"] == "post_outside" for at in plain_houses.corners_of(row))
                low = min(at[1] for row in rows if row["part"] == "gable" for at in plain_houses.corners_of(row))
                self.assertLessEqual(low, high)
                self.assertLess(high - low, 0.1)
                if finish.get("unglazed"):
                    self.assertFalse(any(row["material"] == "glass" for row in rows))
                if finish.get("window_side"):
                    windows = [row for row in rows if row["part"] == "blind_glass"]
                    self.assertTrue(windows)
                    self.assertEqual({row["key"].split("/")[0] for row in windows}, {finish["window_side"]})
