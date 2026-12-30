"""The release's checks of the places built from parts (bake/verification/place_checks.py), on made-up places: each check is green on a place
that holds its rule and names the fault once the rule is broken.

    python3 -m unittest tests.test_place_checks
"""
import inspect
import os
import re
import sys
import unittest
from typing import ClassVar
from unittest import mock

import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
from bake import recipe  # noqa: E402
from bake.planes import planes_faces_stage  # noqa: E402
from bake.room_rules import model_doors  # noqa: E402
from bake.room_rules.room_facts.overlay import HOUSE_MODEL_BY_HAND  # noqa: E402
from bake.room_rules.side_records import kit_house  # noqa: E402
from bake.side_plan import side_record  # noqa: E402
from bake.sockets import curtain_walls, waterway  # noqa: E402
from bake.verification import checks  # noqa: E402
from bake.verification import place_checks as pc  # noqa: E402
from bake.ways import way_records  # noqa: E402

BOX = {"west": 0, "east": 4, "south": 0, "north": 4}
RECORDS = {"wall": {"width": 4.0, "depth": 1.0, "height": 4.0}, "tower": {"width": 3.0, "depth": 3.0, "height": 6.0},
           "gatehouse": {"width": 8.0, "depth": 3.0, "height": 6.0, "wall_width": 5.0}}
KITS = {"plain": {"wall": "wall", "tower": "tower"}}
SPEC = {"kit": "plain", "height": 4.0, "ring": {"outline": [[-15, 15], [15, 15], [15, -15], [-15, -15]], "towers": [[0, "north"]]}}


def river():
    return {"id": "place", "laid": True, "drawn": True, "centre": [2.0, 2.0], "turn": 0,
            "waterway": {"path": [[-20, 0], [0, 0], [0, -20]], "width": 5.0, "levels": [2.0, 1.0]}}


def land(row):
    shape = (40, 40)
    fine, water = np.full(shape, 5.0), np.full(shape, np.nan)
    course = {"centre": row["centre"], **row["waterway"]}
    mask, level = waterway.window(course, (0, 40, 0, 40), BOX["west"], BOX["north"], pc.FINE)
    water[mask] = level[mask]
    fine[mask] = level[mask] - waterway.BED_DEPTH
    return fine, water, mask


def walled():
    row = {"id": "place", "size": [30, 30], "parts": [{"piece": "gatehouse", "at": [0, 13.5], "turn": 0, "scale": 1.0}], "curtain": SPEC,
           "waterway": {"path": [[24, 0], [15, 0], [0, 0]], "width": 5.0, "openings": [{"vertex": 1, "side": "east", "crown": 3.0}]}}
    row["parts"] = row["parts"] + curtain_walls.parts(row, None, RECORDS)
    row["waterway"] = dict(row["waterway"], openings=curtain_walls.ring_openings(row, RECORDS))
    return row


class Drawn(unittest.TestCase):
    def test_a_place_the_bake_did_not_draw_is_named(self):
        rows = [{"id": "a", "laid": True, "drawn": True}, {"id": "b", "laid": True, "drawn": False, "fails": [{"rule": "R6", "detail": "no way"}]},
                {"id": "c", "laid": False, "reason": "refused"}]
        self.assertEqual(pc.undrawn_gems(rows, ["a"]), [])
        self.assertEqual(dict(pc.undrawn_gems(rows, ["a", "b", "c", "d"])), {"b": "no way", "c": "refused", "d": "no bed in the baked world"})
        line = pc.undrawn_line(pc.undrawn_gems(rows, ["a", "b", "c", "d"]), 4)
        for gem, why in (("b", "no way"), ("c", "refused"), ("d", "no bed in the baked world")):
            self.assertIn("%s: %s" % (gem, why), line)


class Channel(unittest.TestCase):
    def test_a_channel_wet_and_cut_from_end_to_end_holds(self):
        row = river()
        fine, water, _mask = land(row)
        self.assertEqual(pc.channel_faults([row], fine, water, BOX), [])

    def test_one_dry_filled_or_wrongly_levelled_point_is_a_fault(self):
        row = river()
        for name in ("dry", "not cut", "at another level"):
            fine, water, mask = land(row)
            j, i = np.argwhere(mask)[len(np.argwhere(mask)) // 2]
            if name == "dry":
                water[j, i] = np.nan
            elif name == "not cut":
                fine[j, i] = 5.0
            else:
                water[j, i] += 0.5
            faults = pc.channel_faults([row], fine, water, BOX)
            self.assertEqual(len(faults), 1, name)
            self.assertIn("1 of", faults[0][1])
            self.assertIn(name, faults[0][1])

    def test_a_channel_the_bake_gave_no_level_is_a_fault(self):
        row = river()
        fine, water, _mask = land(row)
        del row["waterway"]["levels"]
        self.assertEqual(len(pc.channel_faults([row], fine, water, BOX)), 1)


class SlabOverTheRiver(unittest.TestCase):
    FLOOR = 5.0

    def plates(self, built, rect=(1.7, 1.75, 0.625, 0.5)):
        plates = {"9": {"f": self.FLOOR, "c": [rect[0] + rect[2] / 2, rect[1] + rect[3] / 2]}}
        waterway.mark([river()], {"9": {"cls": "indoor", "rect": rect, "built_floor": built}}, plates)
        return plates

    def test_a_slab_over_a_sound_channel_agrees_with_the_land_and_a_land_floor_does_not(self):
        from bake.water import water_verdict
        row = river()
        fine, water, _mask = land(row)
        self.assertEqual(pc.channel_faults([row], fine, water, BOX), [])
        self.assertEqual(water_verdict.plate_faults(fine, BOX, self.plates(True), {}), [])
        self.assertEqual([f[0] for f in water_verdict.plate_faults(fine, BOX, self.plates(False), {})], ["9"])

    def test_a_slab_whose_middle_is_dry_still_stands_on_the_land(self):
        from bake.water import water_verdict
        plates = self.plates(True, (1.7, 2.1, 0.625, 0.5))
        self.assertTrue(plates["9"]["built_floor"])
        self.assertIs(plates["9"]["slab"], False)
        fine, _water, _mask = land(river())
        self.assertEqual(water_verdict.plate_faults(fine, BOX, plates, {}), [])
        self.assertEqual([f[0] for f in water_verdict.plate_faults(fine - 1.0, BOX, plates, {})], ["9"])

    def test_a_world_without_the_planes_stage_has_its_slabs(self):
        self.assertIs(self.plates(True)["9"]["slab"], True)
        self.assertNotIn("slab", self.plates(False)["9"])

    def test_the_planes_stage_decides_again_on_the_centre_it_gave(self):
        over, beside = [2.0125, 2.0], [2.0125, 2.35]
        for first, last, slab in ((over, beside, False), (beside, over, True)):
            for kind in ({}, {"kind": "floor"}, {"kind": "built"}, {"kind": "bridge"}):
                plates = {"9": {"f": self.FLOOR, "c": list(first), **kind}}
                waterway.mark([river()], {"9": {"cls": "indoor", "rect": (1.7, 1.75, 0.625, 0.5), "built_floor": True}}, plates)
                self.assertIs(plates["9"]["slab"], not slab)
                plates["9"]["c"] = last
                waterway.slabs(plates)
                self.assertIs(plates["9"]["slab"], slab, (first, last, kind))
        contract = inspect.getsource(planes_faces_stage.contract)
        self.assertLess(contract.index("waterway.slabs(plates)"), contract.index('("bridge", "built")'), "for every plate, before a kind is passed over")

    def test_a_house_beside_the_river_and_a_place_not_laid_mark_nothing(self):
        self.assertEqual(set(self.plates(True, (1.7, 2.6, 0.625, 0.5))["9"]), {"f", "c"})
        plates = {"9": {}}
        waterway.mark([dict(river(), laid=False)], {"9": {"cls": "indoor", "rect": (1.7, 1.75, 0.6, 0.5)}}, plates)
        self.assertEqual(plates, {"9": {}})


@mock.patch.object(pc, "WALL_KITS", KITS)
@mock.patch.object(curtain_walls, "WALL_KITS", KITS)
@mock.patch.object(curtain_walls, "fault", new=mock.Mock(return_value=""))
class Ring(unittest.TestCase):
    def test_a_ring_as_the_walls_are_laid_holds(self):
        self.assertEqual(pc.ring_faults(walled(), SPEC, RECORDS), [])

    def test_every_wall_module_is_missed(self):
        row = walled()
        for n, part in enumerate(row["parts"]):
            if part["piece"] == "wall":
                broken = dict(row, parts=row["parts"][:n] + row["parts"][n + 1:])
                self.assertTrue(any("open from" in why for why in pc.ring_faults(broken, SPEC, RECORDS)), part)

    def test_a_gatehouse_moved_along_its_wall_opens_a_gap_and_meets_a_wall(self):
        row = walled()
        row["parts"][0] = dict(row["parts"][0], at=[1.5, 13.5])
        faults = pc.ring_faults(row, SPEC, RECORDS)
        self.assertTrue(any("open from" in why for why in faults), faults)
        self.assertTrue(any("stands in gatehouse" in why for why in faults), faults)

    def test_a_module_off_the_ring_or_in_the_river_is_a_fault(self):
        for at, word in (([0, 0], "off the ring"), ([14.5, 0], "in the river's opening")):
            row = walled()
            row["parts"].append({"piece": "wall", "at": at, "turn": 270, "scale": 1.0})
            self.assertTrue(any(word in why for why in pc.ring_faults(row, SPEC, RECORDS)), word)


class Slope(unittest.TestCase):
    def setUp(self):
        self.rooms = {"1": {"floor": 3.0, "core": [2, 6, 2, 6], "sides": "FFSS"}, "2": {"floor": 7.0, "core": [2, 6, 10, 14], "sides": "SFFF"}}
        self.plates = {"1": {"middle": [0, 4], "part": [16, 16]}, "2": {"middle": [0, 3], "part": [16, 16]}}
        self.fine = np.full((40, 40), 3.0)

    def test_the_land_between_the_floors_holds_and_a_pit_is_a_fault(self):
        for lines in ({"1": {"s": "line"}}, {"2": {"n": "line"}}):
            self.assertEqual(pc.slope_faults(lines, self.rooms, self.plates, self.fine), [])
            pit = self.fine.copy()
            pit[8, 4] = 0.3
            self.assertEqual([name for name, _why in pc.slope_faults(lines, self.rooms, self.plates, pit)], ["line"])
        self.assertEqual(pc.slope_faults({"1": {"e": "line"}}, self.rooms, self.plates, pit), [])

    def dip(self, *points):
        fine = self.fine.copy()
        for row, column in points:
            fine[row, column] = 0.3
        return pc.slope_faults({"1": {"s": "line"}}, self.rooms, self.plates, fine)

    def test_a_face_at_an_end_of_the_strip_takes_its_last_line_of_points_and_no_more(self):
        for room, letter in (("1", "T"), ("1", "C"), ("2", "T"), ("2", "C")):
            with self.subTest(room=room, letter=letter):
                self.setUp()
                self.assertEqual(len(self.dip((6, 2))), 1)
                side_record.set_letter(self.rooms[room], "w", letter)
                self.assertEqual(self.dip((6, 2)), [])
                self.assertEqual(len(self.dip((6, 3))), 1)
                self.assertEqual(len(self.dip((6, 5))), 1)
                self.assertEqual(len(self.dip(*((8, column) for column in range(2, 6)))), 1)

    def test_a_face_along_the_slope_leaves_nothing_out(self):
        side_record.set_letter(self.rooms["1"], "s", "C")
        side_record.set_letter(self.rooms["1"], "n", "T")
        side_record.set_letter(self.rooms["2"], "n", "C")
        for column in (2, 5):
            self.assertEqual(len(self.dip((6, column))), 1)

    def test_the_ends_of_a_slope_east_or_west_are_its_north_and_south(self):
        self.rooms["2"]["core"], self.plates["2"]["middle"] = [10, 14, 2, 6], [1, 4]
        side_record.set_letter(self.rooms["1"], "n", "C")
        for row, faults in ((2, 0), (3, 1), (5, 1)):
            fine = self.fine.copy()
            fine[row, 8] = 0.3
            self.assertEqual(len(pc.slope_faults({"1": {"e": "line"}}, self.rooms, self.plates, fine)), faults)

    def test_a_strip_with_faces_at_both_ends_is_never_cut_to_nothing(self):
        rows = [{"sides": "FFFF"}]
        for end in "we":
            side_record.set_letter(rows[0], end, "C")
        self.assertEqual([pc.past_faces(span, "we", rows) for span in ((2, 6), (2, 5), (2, 4), (2, 3))], [(3, 5), (3, 4), (2, 4), (2, 3)])

    def test_a_slope_to_water_is_not_judged(self):
        self.plates["2"]["water"] = 0.0
        self.assertEqual(pc.slope_faults({"1": {"s": "line"}}, self.rooms, self.plates, self.fine - 5.0), [])


class WayFloors(unittest.TestCase):
    def faults(self, said="marble", laid="marble", left="", sky="underground", road="paved"):
        room = {"look_sky": sky, "look": {"materials": {"floor": said}} if said else {}, "exits": {"east": {"road": {"style": road} if road else {}}}}
        return pc.way_floor_faults({"1": room}, {"rooms": {"1": laid} if laid else {}, "left": {left: ["1"]} if left else {}})

    def test_the_floor_a_way_reads_is_the_floor_that_is_laid(self):
        self.assertEqual(self.faults(), [])
        for given in ({"laid": ""}, {"said": ""}, {"laid": "earth"}, {"said": "earth"}, {"laid": "flagstones"}):
            with self.subTest(given):
                self.assertEqual([rid for rid, _why in self.faults(**given)], ["1"])

    def test_a_floor_the_style_does_not_read_is_not_judged(self):
        for given in ({"laid": "", "left": "shell"}, {"laid": "", "sky": "open"}, {"laid": "", "road": ""}, {"said": "", "laid": "rock"}):
            with self.subTest(given):
                self.assertEqual(self.faults(**given), [])


class StandingHouse(unittest.TestCase):
    FILE = "res://src/runtime/houses/hut.tscn"
    TABLE: ClassVar[dict] = {FILE: {"size": [8.0, 6.0, 10.0], "faces": {"front": {"leaves": ["leaf"], "opening": {"width": 1.4, "height": 2.6, "depth": 0.1, "shape": "square"}}}}}

    KIT = kit_house.FOLDER + "hut.json"
    HOBBIT = model_doors.HOBBIT + "hut.json"
    BY_CENSUS: ClassVar[dict] = {"look": {HOUSE_MODEL_BY_HAND: False}}
    BY_HAND: ClassVar[dict] = {"look": {HOUSE_MODEL_BY_HAND: True}}

    def faults(self, part=(10.0, 8.0), pads=(), opening=(1.4, 2.6), down=(-4.0, 6.5), rows=(), file=FILE, face="front", yard=None, room=None):
        cut = {"width": opening[0], "height": opening[1]}
        ways = {"8:east|9:west": {"faces": {"a": {"model": {"file": file, "face": face}, "window": cut}, "b": yard}, "opening": cut, "leaf": {"opening": cut}}}
        with mock.patch.object(model_doors, "table", return_value=dict(self.TABLE, **{file: self.TABLE[self.FILE]})):
            return pc.standing_house_faults({"9": file}, {"9": {"part": list(part), "middle": [2.0, 2.0]}}, pads, ways,
                                            {"9": {"down": {"way": "trapdoor", "at": list(down), "size": [2.0, 2.0], "facing": 0.0}}}, rows, rooms={"9": room} if room else None)

    def test_a_house_of_its_models_plan_holds_and_each_rule_broken_is_named(self):
        rows = [river()]
        self.assertEqual(self.faults(rows=rows), [])
        self.assertTrue(self.faults(part=(16.0, 16.0)))
        self.assertEqual(len(self.faults(opening=(1.1, 2.6))), 3)
        self.assertEqual(len(self.faults(rows=rows, down=(0.0, -4.0))), 1)
        pad = {"rooms": ["9"], "laid": True, "centre": [2.0, 2.0], "half": [5.0, 4.0]}
        self.assertEqual(len(self.faults(rows=rows, pads=[pad])), 1)
        self.assertEqual(self.faults(pads=[pad]), [])

    def test_a_kit_house_is_fitted_to_its_room_and_keeps_the_door_and_river_rules(self):
        self.assertEqual(self.faults(part=(16.0, 16.0), file=self.KIT), [])
        self.assertEqual(len(self.faults(part=(16.0, 16.0), opening=(1.1, 2.6), file=self.KIT)), 3)
        self.assertEqual(len(self.faults(rows=[river()], down=(0.0, -4.0), file=self.KIT)), 1)

    def test_a_hobbit_house_the_census_names_is_fitted_to_its_room_and_keeps_the_door_and_river_rules(self):
        self.assertEqual(self.faults(part=(2.7, 6.0), file=self.HOBBIT, room=self.BY_CENSUS), [])
        self.assertEqual(self.faults(part=(16.0, 16.0), file=self.HOBBIT, room=self.BY_CENSUS), [])
        self.assertEqual(len(self.faults(part=(2.7, 6.0), opening=(1.1, 2.6), file=self.HOBBIT, room=self.BY_CENSUS)), 3)
        self.assertEqual(len(self.faults(rows=[river()], down=(0.0, -4.0), file=self.HOBBIT, room=self.BY_CENSUS)), 1)

    def test_a_hobbit_house_the_hand_layer_names_or_nothing_marks_has_a_room_of_its_own_size(self):
        for room in (self.BY_HAND, {"look": {}}, {}, None):
            with self.subTest(room=room):
                self.assertEqual(self.faults(file=self.HOBBIT, room=room), [])
                self.assertEqual(len(self.faults(part=(2.7, 6.0), file=self.HOBBIT, room=room)), 1)
                self.assertEqual(len(self.faults(part=(16.0, 16.0), file=self.HOBBIT, room=room)), 2)

    def test_the_census_fits_no_scene_to_its_room(self):
        self.assertEqual(len(self.faults(part=(2.7, 6.0), room=self.BY_CENSUS)), 1)

    def test_a_great_house_or_stone_hall_by_hand_in_a_room_of_another_size_is_a_fault(self):
        for name in ("great-house", "stone-hall"):
            file = f"{model_doors.HOBBIT}{name}.json"
            wide, _, deep = model_doors.standing_house(file)["size"]
            for part, wrong in (([wide, deep], False), ([wide - 1.0, deep], True), ([wide / 2.0, deep / 2.0], True)):
                with self.subTest(house=name, part=part):
                    found = pc.standing_house_faults({"9": file}, {"9": {"part": part}}, [], {}, {}, [], rooms={"9": {"house_model": file, **self.BY_HAND}})
                    self.assertEqual(any("plan" in why and "model" in why for _, why in found), wrong)

    def test_a_way_inside_a_house_and_a_yard_gate_opposite_its_door_are_no_fault(self):
        self.assertEqual(self.faults(opening=(1.1, 2.0), file=self.KIT, face="inside"), [])
        yard = {"model": None, "window": {"width": 1.4, "height": 0.67}}
        self.assertEqual(self.faults(part=(16.0, 16.0), file=self.KIT, yard=yard), [])
        self.assertEqual(len(self.faults(part=(16.0, 16.0), opening=(1.4, 2.0), file=self.KIT, yard=yard)), 3)


class Stage(unittest.TestCase):
    def test_each_check_is_judged_where_every_file_it_reads_is_shipped(self):
        shipped = {stage: {names[-1] for names in recipe.RELEASE_STEPS[row.tag].reads} for stage, row in checks.STAGES.items()}
        for name, makers in (("places", (pc.verify_places, pc.water_levels)), ("standing_houses", (pc.verify_standing_houses,))):
            source = "".join(map(inspect.getsource, makers))
            read = set(re.findall(r'_read\(folder, "([^"]+)"\)', source))
            if "way_records.path_in" in source:
                read.add(os.path.basename(way_records.path_in(".")))
            self.assertIn("surface.json", read)
            self.assertEqual(sorted(read - shipped[checks.stage_of(name)]), [], name)
        self.assertEqual((checks.stage_of("places"), checks.stage_of("standing_houses")), (checks.LAND, checks.PIECES))


if __name__ == "__main__":
    unittest.main()
