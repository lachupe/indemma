"""A river led through a composed place: one walled course from its inlet's water to its outlet's (bake/sockets/waterway.py)."""
import types
import unittest

import numpy as np

from bake.inputs import hand_layers, waterway_spec
from bake.planes import planes_faces
from bake.sockets import bed_outline, socket_bed, socket_fit, waterway

BOX = dict(west=0, east=5, north=0, south=-5)
WIN = (0, 48, 0, 48)


def spec():
    return dict(path=[[-32, 0], [-16, 0], [0, 0], [16, 0], [32, 0]], width=5.2, inlet="1", outlet="2",
                openings=[dict(vertex=1, side="west", crown=3.0), dict(vertex=3, side="east", crown=3.0)])


def row():
    return dict(id="river-town", laid=True, centre=[2.5, -2.5], level=5.0, waterway=spec())


def rooms():
    return {"1": {"rect": (0.0, -3.0, 1.0, 1.0), "cls": "water", "exits": [("east", ["9"], ["EXIT"])]},
            "2": {"rect": (4.0, -3.0, 1.0, 1.0), "cls": "water", "exits": []}}


class Course(unittest.TestCase):
    def setUp(self):
        self.row, self.socket = row(), dict(id="river-town", waterway=spec())
        self.courses = waterway.settle([self.socket], [self.row], {"1": 3.0, "2": 2.0})

    def carve(self, win=WIN, courses=None, land=5.0, keep_off=(None, None)):
        j0, j1, i0, i1 = win
        shape = (j1 - j0, i1 - i0)
        owner = np.full((48, 48), -1)
        owner[20:28, 4:12], owner[20:28, 36:44] = 0, 1
        made = {i: dict(rect=r["rect"], terrain="WATER", name="River", exits=[]) for i, r in rooms().items()}
        plates = {"1": dict(ci=7.5, cj=23.5, radii=[8.0]), "2": dict(ci=39.5, cj=23.5, radii=[8.0])}
        context = types.SimpleNamespace(rivers=[], plate_index={"1": 0, "2": 1}, canyon_members=None, canyon_halves={}, falls=[])
        high = np.full(shape, land)
        return planes_faces.carve_and_fill(
            high, win, made, ["1", "2"], plates, {"1": (3.0, 0, 0), "2": (2.0, 0, 0)}, {"1": "water", "2": "water"},
            owner[j0:j1, i0:i1], np.zeros(shape, bool), context, {}, high, np.full((48, 48), land), None, np.zeros(1), BOX,
            keep_off=keep_off, waterways=self.courses if courses is None else courses)

    def test_the_final_land_is_wet_and_cut_from_inlet_to_outlet_and_nowhere_else(self):
        dry = self.carve(courses=[])
        out, wet, _level, info = self.carve()
        channel, level = waterway.window(self.courses[0], WIN, BOX["west"], BOX["north"], 8)
        self.assertFalse(dry[1][channel].all())
        self.assertTrue(wet[channel].all())
        self.assertTrue((out[channel] <= level[channel] - waterway.BED_DEPTH + 1e-6).all())
        self.assertTrue(np.array_equal(out[~channel], dry[0][~channel]))
        self.assertTrue(np.array_equal(wet[~channel], dry[1][~channel]))
        run = [info["_reach_level"][23, i] for i in range(48) if wet[23, i]]
        self.assertEqual(run, sorted(run, reverse=True))

    def test_the_channel_wins_over_a_dry_rooms_land(self):
        channel, _level = waterway.window(self.courses[0], WIN, BOX["west"], BOX["north"], 8)
        self.assertTrue(self.carve(land=20.0)[1][channel].all())

    def test_the_channel_runs_on_where_a_dry_core_keeps_a_rooms_own_water_off(self):
        near = np.zeros((48, 48), bool)
        near[:, 10:12] = True
        channel, level = waterway.window(self.courses[0], WIN, BOX["west"], BOX["north"], 8)
        self.assertTrue((channel & near).any())
        out, wet, _level, _info = self.carve(keep_off=(None, near))
        self.assertTrue(wet[channel].all())
        self.assertTrue((out[channel] <= level[channel] - waterway.BED_DEPTH + 1e-6).all())
        self.assertFalse(wet[near & ~channel].any())

    def test_two_windows_draw_one_course(self):
        whole, part = self.carve(), self.carve((8, 40, 16, 40))
        channel, _level = waterway.window(self.courses[0], (8, 40, 16, 40), BOX["west"], BOX["north"], 8)
        self.assertTrue(np.array_equal(whole[0][8:40, 16:40][channel], part[0][channel]))

    def test_levels_fall_between_the_openings_only(self):
        self.assertEqual(self.row["waterway"]["levels"], [3.0, 2.6667, 2.3333, 2.0])
        self.assertEqual(self.socket["waterway"]["levels"], self.row["waterway"]["levels"])
        with self.assertRaisesRegex(ValueError, "uphill"):
            waterway.levels(spec(), 1.0, 2.0)

    def test_a_part_over_the_water_stands_on_its_stretch(self):
        self.row["parts"] = [dict(piece="pier", at=[8, 1], over_water=-0.5), dict(piece="house", at=[8, 9])]
        waterway.settle([self.socket], [self.row], {"1": 3.0, "2": 2.0})
        self.assertAlmostEqual(self.row["level"] + self.row["parts"][0]["rise"], 2.3333 - 0.5, places=3)
        self.assertEqual(self.row["parts"][1], dict(piece="house", at=[8, 9]))

    def test_the_bed_holds_its_channel(self):
        held = dict(self.row, half=[20.0, 20.0], rooms={"7": "away"}, drawn=True)
        fine = np.full((48, 48), 9.0)
        socket_fit.hold_beds([held], fine, BOX["west"], BOX["north"], 8)
        channels = waterway.Held([held], fine.shape, BOX["west"], BOX["north"], 8)
        channels.hold(fine)
        channel, level = waterway.window(self.courses[0], WIN, BOX["west"], BOX["north"], 8)
        self.assertTrue(np.allclose(fine[channel], (level - waterway.BED_DEPTH)[channel]))
        self.assertEqual(fine[23 - 6, 24], 5.0)
        self.assertTrue(np.array_equal(channels.mask, channel))

    def test_a_gem_without_a_channel_or_a_bed_holds_nothing(self):
        for other in (dict(self.row, laid=False), {k: v for k, v in self.row.items() if k != "waterway"}):
            channels = waterway.Held([other], (48, 48), BOX["west"], BOX["north"], 8)
            fine = np.full((48, 48), 9.0)
            channels.hold(fine)
            self.assertFalse(channels.mask.any())
            self.assertTrue((fine == 9.0).all())


class Faults(unittest.TestCase):
    def test_a_course_between_its_two_waters_is_sound(self):
        self.assertEqual(waterway.course_faults(row(), rooms()), [])

    def test_refuse_a_missing_end_and_unrelated_water(self):
        bad = row()
        bad["waterway"]["path"][0] = [-12, 0]
        self.assertIn("misses its inlet", waterway.course_faults(bad, rooms())[0][1])
        between = dict(rooms(), **{"3": {"rect": (2.0, -3.0, 1.0, 1.0), "cls": "water"}})
        self.assertEqual(waterway.course_faults(row(), between), [("3", "the waterway runs into unrelated water")])

    def test_a_portal_opening_stands_on_its_rooms_exit(self):
        good = row()
        good["waterway"]["path"][1] = [-24, 0]
        good["waterway"]["openings"][0]["portal"] = "1"
        self.assertEqual(waterway.course_faults(good, rooms()), [])
        self.assertEqual(waterway.portals(good["waterway"]), ["1"])
        good["waterway"]["path"][1] = [-20, 0]
        self.assertIn("edge", waterway.course_faults(good, rooms())[0][1])
        good["waterway"]["openings"][0]["side"] = "east"
        self.assertIn("no west exit", waterway.course_faults(good, rooms())[0][1])

    def test_the_schema_refuses_openings_off_the_path(self):
        self.assertEqual(waterway_spec.fault(row()), "")
        for at in ([0, 3], [3, 1], [1, 4], [1]):
            bad = row()
            bad["waterway"]["openings"] = [dict(vertex=i, side="west", crown=3.0) for i in at]
            self.assertNotEqual(waterway_spec.fault(bad), "", at)

    def test_land_gate_and_water_cut(self):
        town = dict(turn=0, cells=[[247, -173], [248, -173]], bed_cells=[[247, -173], [248, -173], [247, -174]],
                    centre=[247.5, -173.5], waterway=dict(path=[[24, 8], [-3, 8], [-8, 4], [-8, -24]], width=5.2))
        point, normal = socket_bed.door_point(town, (15.5, 16), town["centre"], "south", 8)
        self.assertEqual(point, (248, -173.5))
        self.assertEqual(normal, (0, -1))
        plate = bed_outline.with_notches({}, town)
        self.assertGreater(bed_outline.carve(plate, -8, 0, -4, 16), 0)
        self.assertLess(bed_outline.carve(plate, -3, 0, -4, 16), 0)

    def town(self):
        made = {"11214": {"rect": (246.5, -172.5, 1.0, 1.0), "exits": [("south", ["1258012"], ["EXIT"])]},
                "11603": {"rect": (247.5, -174.5, 1.0, 1.0), "exits": [("north", ["1258012"], ["EXIT"])]}}
        walks = [{"room": "11214", "direction": "north", "at": [247.0, -172.5], "out": [0.0, 1.0]},
                 {"room": "11603", "direction": "south", "at": [248.0, -173.5], "out": [0.0, -1.0]}]
        exits = [dict(key="11214 south", room="11214", direction="south", side="N", at=-8.0),
                 dict(key="11603 north", room="11603", direction="north", side="S", at=8.0)]
        return dict(exits=exits), made, walks

    def test_land_approaches_align_with_actual_exit_faces(self):
        row, rooms, walks = self.town()
        self.assertEqual(waterway.approach_faults(row["exits"], rooms, walks), [])
        walks[0]["at"] = [246.0, -172.5]
        self.assertIn("exit face", waterway.approach_faults(row["exits"], rooms, walks)[0][1])
        walks[0]["at"] = [247.0, -172.5]
        walks[1]["out"] = [0.0, 1.0]
        self.assertIn("faces away", waterway.approach_faults(row["exits"], rooms, walks)[0][1])
        walks[1]["out"] = [0.0, -1.0]
        rooms["11214"]["exits"] = [("north", ["1258012"], ["EXIT"])]
        self.assertIn("not an exit", waterway.approach_faults(row["exits"], rooms, walks)[0][1])

    def test_cut_bed_checks_dry_interior_when_five_probes_miss(self):
        spec = next(r for r in hand_layers.gems() if r["id"] == "gem.tharbad")
        row = dict(id=spec["id"], laid=True, carrier="11214", centre=[247.5, -173.5],
                   half=[15.5, 16], level=2.2, waterway=spec["waterway"], notches=[[247.5, -174.5, 248.5, -173.5]])
        samples = []

        def level(x, y):
            samples.append((x, y))
            return row["level"]

        self.assertFalse(socket_fit.post([row], level, [], []))
        self.assertGreater(len(samples), 5)
        for x, y in samples:
            self.assertTrue(socket_fit.held_part(row, x - 247.5 * 16, y + 173.5 * 16, 15, 15.5))
        bad = socket_fit.post([dict(row)], lambda x, y: 2.4 if (x, y) == samples[-1] else 2.2, [], [])
        self.assertIn("off its level", bad[0][1]["detail"])
        flooded = dict(row, waterway=dict(spec["waterway"], width=100))
        self.assertIn("no point", socket_fit.post([flooded], level, [], [])[0][1]["detail"])


if __name__ == "__main__":
    unittest.main()
