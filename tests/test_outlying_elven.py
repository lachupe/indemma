import unittest
from types import SimpleNamespace

from tools.house_lab import block_roof, elven_dress, elven_roofs

PARTS = elven_roofs.read(elven_roofs.LOOKS_PATH.with_name("parts.json"))["pieces"]
SPEC = {part: spec for spec in PARTS.values() for part in spec.get("takes", [])}


def check_bounds(test, rows):
    for row in rows:
        if row["shape"] == "profile" and row["part"] in SPEC:
            low, high = SPEC[row["part"]]["size"]
            test.assertTrue(all(a - 1e-3 <= v <= b + 1e-3 for a, v, b in zip(low, row["size"], high, strict=True)), (row["key"], row["size"]))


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

    def test_weathered_and_coastal_gables_fit_their_parts_at_frame_scale(self):
        looks = elven_roofs.read(elven_roofs.LOOKS_PATH)
        for frame, place in looks["places"].items():
            if "wears" not in place and "ornament_of" not in place:
                continue
            with self.subTest(frame=frame):
                local = elven_roofs.looks_for(looks, place)
                look = elven_dress.worn(place, "")
                shape = elven_roofs.shape_for(local, place, look, "")
                profile = block_roof.Profile(**shape["profile"])
                finish = elven_roofs.finish_of(local, shape, look)
                for gables in (("north", "south"), ("north",)):
                    cover = block_roof.Cover(block_roof.Cell("1", 0, 0), (), gables, tuple(block_roof.SIDES), ())
                    rows = elven_dress.rows_of(cover, profile, finish, wearer=elven_dress.Wearer(frame))
                    check_bounds(self, rows)

    def test_joined_coastal_ridge_splits_the_four_metre_run(self):
        looks = elven_roofs.read(elven_roofs.LOOKS_PATH)
        place = looks["places"]["space:the-grey-havens"]
        local = elven_roofs.looks_for(looks, place)
        shape = elven_roofs.shape_for(local, place, "", "")
        profile = block_roof.Profile(**shape["profile"])
        cell = block_roof.Cell("1", 0, 0, 0.5, 0.5)
        cover = block_roof.Cover(cell, ("east",), ("west",), ("north", "south", "west"), ())
        rows = elven_dress.rows_of(cover, profile, elven_roofs.finish_of(local, shape, ""))
        crests = [row for row in rows if row["key"].startswith("ridge/east-")]
        self.assertEqual(len(crests), 2)
        self.assertEqual({row["part"] for row in crests}, {"crest_wave"})
        self.assertAlmostEqual(sum(row["size"][0] - 0.05 for row in crests), cell.reach("east"))
        check_bounds(self, rows)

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
        from bake.room_rules.side_records import kit_house
        from tools.house_lab import plain_houses

        for path in plain_houses.OUT.glob("*.json"):
            design = kit_house.Design.read(path.stem)
            finish = kit_house.kinds()["walls"][design.wall].get("elven")
            if not finish:
                continue
            with self.subTest(design=path.stem):
                rows = elven_roofs.read(path)["placements"]
                check_bounds(self, rows)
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
