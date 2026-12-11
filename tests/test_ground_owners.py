import itertools
import unittest

from bake.ground_owners import ground_owners as owners


def cell_rect(x, y):
    return (x - 0.5, y - 0.5, x + 0.5, y + 0.5)


def fixture():
    rooms = {
        "1": ("", 0, cell_rect(0, 0)),
        "2": ("", 0, cell_rect(1, 0)),
        "3": ("", 0, (1.75, -0.5, 2.75, 0.5)),
        "4": ("", 1, cell_rect(0, 0)),
        "5": ("", 0, cell_rect(5, 5)),
        "6": ("", 0, cell_rect(6, 5)),
        "10": ("", 0, (9.75, 9.75, 10.25, 10.25)),
        "11": ("", 0, (10.0, 10.0, 10.5, 10.5)),
        "20": ("space:town", 0, cell_rect(0, 0)),
        "21": ("space:town", 0, (1.6, -0.4, 2.4, 0.4)),
        "30": ("space:bare", 0, cell_rect(0, 0)),
        "31": ("space:bare", 0, (0.7, -0.3, 1.3, 0.3)),
        "40": ("", 0, cell_rect(40, 0)),
        "41": ("", 0, (49.5, -0.5, 49.833, -0.167)),
        "42": ("", 0, (49.833, -0.5, 50.167, -0.167)),
        "43": ("", 0, (50.167, -0.5, 50.5, -0.167)),
        "44": ("", 0, (49.5, -0.167, 50.5, 0.5)),
        "45": ("space:bare", 0, cell_rect(4, 0)),
    }
    space_of = {"10": "space:tower", "11": "space:tower", "20": "space:town", "21": "space:hut", "30": "space:bare", "31": "space:shed"}
    spaces = {
        "space:tower": {"display": "miniature", "model": "res://tower.glb", "parent": "", "inside": False, "front": {"room": "1", "dir": "north"},
                        "front_fit": {"at": [10.0, 10.0], "size": [1.0, 1.0]}},
        "space:town": {"display": "portal", "parent": "", "inside": False, "front": {"room": "2", "dir": "east"},
                       "front_fit": {"at": [20.0, 0.0], "size": [2.0, 1.0]}},
        "space:hut": {"display": "miniature", "model": "res://hut.glb", "parent": "space:town", "inside": False, "front": {"room": "20", "dir": "east"},
                      "front_fit": {"at": [2.0, 0.0], "size": [1.0, 1.0]}},
        "space:bare": {"display": "portal", "parent": "", "inside": False, "front": {"room": "2", "dir": "west"},
                       "front_fit": {"at": [30.0, 0.0], "size": [1.0, 1.0]}},
        "space:shed": {"display": "miniature", "model": "res://shed.glb", "parent": "space:bare", "inside": False, "front": {"room": "30", "dir": "east"},
                       "front_fit": {"at": [1.0, 0.0], "size": [1.0, 1.0]}},
        "space:den": {"display": "portal", "icon": "cave", "parent": "", "inside": False, "front": {"room": "1", "dir": "west"},
                      "front_fit": {"at": [-3.0, 0.0], "size": [1.0, 1.0]}},
    }
    claims = {
        "": {(10, 10, 0): "space:tower", (20, 0, 0): "space:town", (21, 0, 0): "space:town", (30, 0, 0): "space:bare", (-3, 0, 0): "space:den"},
        "space:town": {(2, 0, 0): "space:hut"},
        "space:bare": {(1, 0, 0): "space:shed"},
    }
    owned = {(0, 0), (1, 0), (2, 0), (3, 0), (5, 5), (6, 5), (10, 10), (20, 0), (-3, 0), (40, 0), (50, 0)}
    grounds = {"space:tower": {"taken": [(10, 10)]}, "space:shed": {"taken": [(1, 0)]}}
    return owners.Inputs(rooms, space_of, spaces, claims, holds=["1"], fixed=["5"], lifted=["6"], owned=lambda cell: tuple(cell) in owned,
                         frame_lands=["space:town"], space_grounds=grounds, modelled=MODELLED)


MODELLED = {"40": ("40", False), "41": ("41", False), "43": ("43", True), "45": ("45", False)}


def whens_of(record):
    found = set()
    for held in record["frames"].values():
        for cells in held["storeys"].values():
            for rects in cells.values():
                for rect in rects:
                    found.update(when for _drawer, when in rect[4] if when)
    return sorted(found)


class OneOwner(unittest.TestCase):
    def setUp(self):
        self.record = owners.compose(fixture())

    def test_every_listed_cell_is_tiled_once_and_every_chain_ends_on_the_base(self):
        self.assertEqual(owners.faults(self.record), [])

    def test_every_point_has_one_owner_in_every_state(self):
        whens = whens_of(self.record)
        points = [(frame, storey, (x + dx, y + dy)) for frame, storey, x, y in (("", 0, 0, 0), ("", 0, 2, 0), ("", 0, 10, 10), ("", 0, 21, 0),
                                                                                  ("space:town", 0, 2, 0), ("space:bare", 0, 1, 0), ("", 0, 7, 7))
                  for dx in (-0.45, -0.15, 0.15, 0.45) for dy in (-0.45, -0.15, 0.15, 0.45)]
        for size in range(len(whens) + 1):
            for holds in itertools.combinations(whens, size):
                for frame, storey, point in points:
                    chain = owners.chain_at(self.record, frame, storey, point)
                    self.assertIsInstance(owners.owner(chain, set(holds)), str)

    def test_the_land_keeps_a_room_it_holds_and_a_cell_nobody_takes(self):
        self.assertEqual(owners.chain_at(self.record, "", 0, (0.0, 0.0)), [["land", ""]])
        self.assertEqual(owners.chain_at(self.record, "", 0, (7.0, 7.0)), [["land", ""]])
        self.assertEqual(owners.chain_at(self.record, "", 0, (5.0, 5.0)), [["land", ""]])
        self.assertEqual(owners.chain_at(self.record, "", 0, (6.0, 5.0)), [["land", ""]])

    def test_a_plate_off_its_cell_owns_its_rect_and_the_land_the_rest(self):
        self.assertEqual(owners.owner(owners.chain_at(self.record, "", 0, (2.6, 0.0)), {"seen:3"}), "room:3")
        self.assertEqual(owners.owner(owners.chain_at(self.record, "", 0, (2.6, 0.0)), set()), "land")
        self.assertEqual(owners.owner(owners.chain_at(self.record, "", 0, (3.4, 0.0)), {"seen:3"}), "land")
        self.assertEqual(owners.owner(owners.chain_at(self.record, "", 0, (1.6, 0.0)), {"seen:2", "seen:3"}), "land")
        self.assertEqual(owners.owner(owners.chain_at(self.record, "", 0, (1.4, 0.0)), {"seen:2", "seen:3"}), "room:2")

    def test_under_a_standing_model_the_ground_round_it_draws_and_the_rooms_only_inside(self):
        at = (10.1, 10.1)
        chain = owners.chain_at(self.record, "", 0, at)
        self.assertEqual(owners.owner(chain, {"shown:space:tower", "seen:10", "seen:11"}), "foot:space:tower")
        self.assertEqual(owners.owner(chain, {"shown:space:tower", "inside:space:tower"}), "room:10")
        self.assertEqual(owners.owner(chain, set()), "land")
        self.assertEqual(owners.owner(owners.chain_at(self.record, "", 0, (10.4, 9.6)), {"shown:space:tower", "inside:space:tower"}), "foot:space:tower")

    def test_a_frame_with_land_fills_under_a_standing_hut_with_its_surround(self):
        chain = owners.chain_at(self.record, "space:town", 0, (2.0, 0.0))
        self.assertEqual(owners.owner(chain, {"shown:space:hut"}), "surround")
        self.assertEqual(owners.owner(chain, {"inside:space:hut"}), "room:21")
        self.assertEqual(owners.owner(owners.chain_at(self.record, "space:town", 0, (2.45, 0.45)), {"inside:space:hut"}), "surround")

    def test_a_frame_without_land_lays_the_foot_under_a_standing_shed(self):
        chain = owners.chain_at(self.record, "space:bare", 0, (1.0, 0.0))
        self.assertEqual(owners.owner(chain, {"shown:space:shed"}), "foot:space:shed")
        self.assertEqual(owners.owner(chain, {"shown:space:shed", "inside:space:shed"}), "room:31")
        self.assertEqual(owners.owner(chain, set()), "surround")

    def test_a_footprint_on_the_lands_own_cell_stays_the_lands(self):
        self.assertEqual(owners.chain_at(self.record, "", 0, (20.0, 0.0)), [["land", ""]])
        self.assertEqual(owners.owner(owners.chain_at(self.record, "", 0, (21.0, 0.0)), {"shown:space:town"}), "foot:space:town")
        self.assertEqual(owners.chain_at(self.record, "", 0, (-3.0, 0.0)), [["land", ""]])

    def test_under_a_house_model_the_land_draws_until_the_body_is_inside(self):
        chain = owners.chain_at(self.record, "", 0, (40.0, 0.0))
        self.assertEqual(owners.owner(chain, {"seen:40"}), "land")
        self.assertEqual(owners.owner(chain, {"seen:40", "inside:house:40"}), "room:40")

    def test_in_a_group_of_rooms_only_the_modelled_ones_wait_for_the_body(self):
        seen = {"seen:%d" % n for n in range(41, 45)}
        self.assertEqual(owners.owner(owners.chain_at(self.record, "", 0, (49.6, -0.4)), seen), "land")
        self.assertEqual(owners.owner(owners.chain_at(self.record, "", 0, (49.6, -0.4)), seen | {"inside:house:41"}), "room:41")
        self.assertEqual(owners.owner(owners.chain_at(self.record, "", 0, (50.0, -0.4)), seen), "room:42")
        self.assertEqual(owners.owner(owners.chain_at(self.record, "", 0, (50.0, 0.2)), seen), "room:44")

    def test_a_model_that_keeps_the_body_outside_leaves_its_rooms_to_the_land(self):
        chain = owners.chain_at(self.record, "", 0, (50.4, -0.4))
        self.assertEqual(owners.owner(chain, set(whens_of(self.record))), "land")

    def test_a_house_model_in_a_frame_leaves_its_room_to_the_frame_until_the_body_is_inside(self):
        chain = owners.chain_at(self.record, "space:bare", 0, (4.0, 0.0))
        self.assertEqual(owners.owner(chain, {"seen:45"}), "surround")
        self.assertEqual(owners.owner(chain, {"seen:45", "inside:house:45"}), "room:45")

    def test_a_storey_over_the_land_is_not_the_grounds(self):
        self.assertNotIn("1", self.record["frames"][""]["storeys"])


class TheLandFollowsTheOwners(unittest.TestCase):

    def setUp(self):
        from bake.land_inputs import land_inputs
        self.inputs = fixture()
        self.record = owners.compose(self.inputs)
        plates, self.held = land_inputs.plates_of(self.inputs)
        self.whole, self.partial = land_inputs.plate_cut(plates)

    def cut(self, point, holds):
        cell = (int(round(point[0])), int(round(point[1])))
        if cell in self.whole or any(x0 < point[0] < x1 and y0 < point[1] < y1 for x0, y0, x1, y1 in self.partial):
            return True
        return any(rect[0] < point[0] < rect[2] and rect[1] < point[1] < rect[3] and owners.owner(owners.chain_at(self.record, "", 0, point), holds) == "room:" + rid
                   for rid, rect in self.held.items())

    def states(self):
        whens = whens_of(self.record)
        everything_seen = {when for when in whens if not when.startswith(owners.INSIDE)}
        yield everything_seen
        for when in whens:
            if when.startswith(owners.INSIDE):
                yield everything_seen | {when}

    def test_no_point_the_land_owns_is_cut_from_it_in_any_state(self):
        cells = [tuple(int(part) for part in key.split(",")) for key in self.record["frames"][""]["storeys"]["0"]]
        points = [(x + dx, y + dy) for x, y in cells for dx in (-0.45, -0.3, -0.15, 0.0, 0.15, 0.3, 0.45) for dy in (-0.45, -0.3, -0.15, 0.0, 0.15, 0.3, 0.45)]
        holes = []
        for holds in self.states():
            for point in points:
                if self.cut(point, holds) and owners.owner(owners.chain_at(self.record, "", 0, point), holds) == "land":
                    holes.append((point, sorted(holds)))
        self.assertEqual(holes, [])

    def test_a_house_models_rooms_are_cut_by_the_game_and_a_closed_ones_never(self):
        self.assertEqual(sorted(self.held), ["40", "41"])
        self.assertNotIn((40, 0), self.whole)
        self.assertNotIn("43", self.held)
        self.assertFalse(any(rect[0] >= 50.167 - 1e-6 and rect[2] <= 50.5 + 1e-6 and rect[3] <= -0.167 + 1e-6 for rect in self.partial))


class Faults(unittest.TestCase):
    def test_a_gap_an_overlap_and_a_chain_with_no_end_are_faults(self):
        gap = {"frames": {"": {"base": "land", "storeys": {"0": {"0,0": [[-0.5, -0.5, 0.0, 0.5, [["land", ""]]]]}}}}}
        self.assertTrue(any("cover" in fault for fault in owners.faults(gap)))
        twice = {"frames": {"": {"base": "land", "storeys": {"0": {"0,0": [[-0.5, -0.5, 0.5, 0.5, [["land", ""]]], [-0.5, -0.5, 0.0, 0.5, [["land", ""]]]]}}}}}
        self.assertTrue(any("overlap" in fault for fault in owners.faults(twice)))
        open_end = {"frames": {"": {"base": "land", "storeys": {"0": {"0,0": [[-0.5, -0.5, 0.5, 0.5, [["room:1", "seen:1"]]]]}}}}}
        self.assertTrue(any("unconditional" in fault for fault in owners.faults(open_end)))


if __name__ == "__main__":
    unittest.main()
