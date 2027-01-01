# reads: world
import copy
import json
import math
import unittest
from itertools import permutations
from pathlib import Path

import numpy as np

from bake.shared import keys, mapxml, paths
from bake.side_pieces import street_rows, wall_owners
from bake.tools import house_walls_census
from tools.house_lab import street_rows as drawn

ROOT = Path(__file__).resolve().parents[1]
WORLD = ROOT / "data" / "world"
RECORD = ROOT / "tests" / "house_walls_ratchet.json"
CELL = 16.0
TOWN = "space:the-grey-havens"
LANE, STREET, ALLEY = "1685", "1680", "1688"
FACES = {(LANE, "east"): (6.0, 16.0), (STREET, "west"): (6.0, 16.0), (ALLEY, "north"): (0.0, 24.0)}
ALL_FACES = set(FACES) | {("1616", "west"), ("1637", "west"), ("1642", "north"), ("1669", "south"), ("1670", "east")}
WAYS = {LANE: {"north": "1686", "south": "1684", "east": ALLEY}, STREET: {"north": "1679", "south": "1681", "east": "1635", "west": ALLEY},
        ALLEY: {"east": STREET, "west": LANE}}
HOUSES = {"workshop": ((-12.0, -5.0), 4.15, 6.55), "house": ((-5.0, 3.0), 4.55, 6.75), "merchant": ((3.0, 12.0), 5.20, 7.80)}
LIGHT_DEEP = (-0.15, 0.20)
BAKED = (WORLD / "side_pieces.bin").exists()


def corners(piece):
    turn = math.radians(piece["yaw"])
    if piece["shape"] == "hull":
        points = piece["points"]
    else:
        x, y, z = (v / 2 for v in piece["size"])
        deep = LIGHT_DEEP if piece["part"] == "gable_light" else (-z, z)
        points = [(a, b, c) for a in (-x, x) for b in (-y, y) for c in deep]
    middle = piece["origin"]
    return np.array([[middle[0] + x * math.cos(turn) + z * math.sin(turn), middle[1] + y, middle[2] - x * math.sin(turn) + z * math.cos(turn)] for x, y, z in points])


def box_of(piece):
    points = corners(piece)
    return points.min(axis=0), points.max(axis=0)


def town(lane=(40.5, -86.5, 0.5, 1.0), street=(42.5, -86.5, 1.0, 1.0), alley=(41.0, -86.5, 1.5, 0.375), frame=TOWN):
    rows = {rid: [*rect, 0, 0.0, 1.0, "kkkk", "open"] for rid, rect in ((LANE, lane), (STREET, street), (ALLEY, alley))}
    return {"frames": {frame: {"rooms": rows}}, "edges": []}


class Rows(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.table = drawn.rows()
        cls.stored = street_rows.read(street_rows.PLANS_PATH)
        cls.row = street_rows.rows(keys.map_resolver())[0]
        cls.houses = {house["name"]: house for house in cls.stored["crab_alley"]}

    def pieces(self, *parts, house=None):
        return [p for name, plan in self.houses.items() if house in (None, name) for p in plan["placements"] if not parts or p["part"] in parts]


class Design(Rows):
    def test_the_stored_houses_are_the_ones_the_design_gives(self):
        self.assertEqual(self.stored, json.loads(json.dumps(drawn.plans())))

    def test_the_row_is_three_houses_of_the_stated_size(self):
        self.assertEqual({name: (tuple(plan["span"]), plan["eave"], plan["ridge"]) for name, plan in self.houses.items()}, HOUSES)
        west, south, east, north = self.table["crab_alley"]["footprint"]
        self.assertEqual((west, south, east, north), (656.0, -1378.0, 680.0, -1368.0))

    def test_every_part_stays_on_the_lot(self):
        for name, houses in self.stored.items():
            west, south, east, north = self.table[name]["footprint"]
            x, z = (east - west) / 2, (north - south) / 2
            for house in houses:
                for piece in house["placements"]:
                    low, high = box_of(piece)
                    self.assertTrue(low[0] >= -x - 1e-6 and high[0] <= x + 1e-6 and low[2] >= -z - 1e-6 and high[2] <= z + 1e-6, (name, piece["key"]))
                    self.assertGreater(min(piece["size"]), 0, (name, piece["key"]))

    def test_well_passage_roofs_meet_at_the_tile_line_and_the_shutter_faces_the_well(self):
        atelier, lodging = self.stored["well_passage"]
        for house, span in ((atelier, [0, 8]), (lodging, [-8, 0])):
            self.assertEqual(house["span"], span)
            self.assertEqual(house["ridge"], 5.1)
            for piece in house["placements"]:
                if piece["part"] == "roof_plane":
                    low, high = box_of(piece)
                    self.assertAlmostEqual(low[2] if house is lodging else high[2], 0)
        boards = [piece for piece in atelier["placements"] if piece["part"] == "shutter_board"]
        self.assertEqual({piece["yaw"] for piece in boards}, {180})
        self.assertTrue(all(piece["origin"][2] < -7 for piece in boards))

    def test_shutters_lie_in_the_wall_and_the_workshop_alone_has_them(self):
        boards = self.pieces("shutter_board")
        self.assertEqual({yaw: len([p for p in boards if p["yaw"] == yaw]) for yaw in {p["yaw"] for p in boards}}, {0.0: 12, 270.0: 12})
        self.assertEqual(len(boards), len(self.pieces("shutter_board", house="workshop")))
        for board in boards:
            low, high = box_of(board)
            face = 5.0 - drawn.SET_BACK if board["yaw"] == 0.0 else 12.0 - drawn.SET_BACK
            front = high[2] if board["yaw"] == 0.0 else -low[0]
            self.assertAlmostEqual(face - front, 0.30, places=3)

    def test_the_alley_shutter_stands_in_the_middle_of_the_left_bay(self):
        boards = [box_of(p) for p in self.pieces("shutter_frame") if p["yaw"] == 0.0]
        left, right = min(low[0] for low, _ in boards) + 12.0, max(high[0] for _, high in boards) + 12.0
        light = next(box_of(p) for p in self.pieces("gable_light", house="workshop"))
        self.assertAlmostEqual(left - drawn.PIER[1], light[0][0] + 12.0 - right, places=3)

    def test_the_merchants_carving_is_over_the_middle_window_alone(self):
        leaves = [box_of(p) for p in self.pieces("leaf_fan", house="merchant")]
        lights = sorted(p["origin"][0] for p in self.pieces("gable_light", house="merchant") if p["yaw"] == 0.0)
        self.assertEqual((len(leaves), len(lights)), (3, 3))
        low, high = min(a[0] for a, _ in leaves), max(b[0] for _, b in leaves)
        self.assertAlmostEqual((low + high) / 2.0, lights[1], places=3)
        self.assertTrue(lights[1] - 0.78 < low and high < lights[1] + 0.78)

    def test_the_ends_show_a_shutter_to_the_lane_and_paired_lights_to_the_street(self):
        self.assertEqual({p["yaw"] for p in self.pieces("gable_light") if p["yaw"]}, {90.0})
        self.assertEqual(len([p for p in self.pieces("gable_light", house="merchant") if p["yaw"] == 90.0]), 2)

    def test_the_parts_and_materials_are_in_the_kit(self):
        kit = json.loads((ROOT / "data/house_kit/parts.json").read_text(encoding="utf-8"))["pieces"]["gable_light"]
        materials = json.loads((ROOT / "data/house_kit/materials.json").read_text(encoding="utf-8"))["materials"]
        for piece in self.pieces():
            self.assertIn(piece["material"], materials, piece["key"])
            self.assertNotIn("way", piece)
        for light in self.pieces("gable_light"):
            for value, least, most in zip(light["size"], *kit["size"], strict=True):
                self.assertTrue(least <= value <= most, light["key"])

    def test_no_house_uses_one_key_twice(self):
        for plan in self.houses.values():
            made = [p["key"] for p in plan["placements"]]
            self.assertEqual(len(made), len(set(made)))


class Closed(Rows):
    def covered(self, yaw, along, up, parts):
        out = 0 if yaw in (90.0, 270.0) else 2
        for piece in self.pieces(*parts):
            low, high = box_of(piece)
            near = {0.0: high[2] > 4.0, 180.0: low[2] < -4.0, 90.0: high[0] > 11.0, 270.0: low[0] < -11.0}[yaw]
            if near and low[2 - out] - 1e-6 <= along <= high[2 - out] + 1e-6 and low[1] <= up <= high[1]:
                return True
        return False

    def test_the_long_face_to_the_alley_has_no_gap_from_the_ground_to_the_eaves(self):
        for (low, high), eave, _ in HOUSES.values():
            for along in np.arange(max(low, -11.7) + 0.01, min(high, 11.7), 0.05):
                for up in np.arange(-0.3, eave - 0.02, 0.1):
                    for yaw in (0.0, 180.0):
                        self.assertTrue(self.covered(yaw, along, up, ("base_course", "shutter_back")), (yaw, along, up))

    def test_both_end_walls_have_no_gap(self):
        for yaw, eave in ((270.0, 4.15), (90.0, 5.20)):
            for along in np.arange(-4.7, 4.7, 0.05):
                for up in np.arange(-0.3, eave - 0.02, 0.1):
                    self.assertTrue(self.covered(yaw, along, up, ("base_course", "shutter_back")), (yaw, along, up))

    def test_the_roofs_cover_the_whole_lot_and_step_only_at_the_joins(self):
        roofs = [box_of(p) for p in self.pieces("roof_plane", "verge_board")]
        for x in np.arange(-11.98, 12.0, 0.1):
            for z in (-4.9, -2.0, 0.0, 2.0, 4.9):
                self.assertTrue(any(low[0] <= x <= high[0] and low[2] <= z <= high[2] for low, high in roofs), (x, z))

    def test_the_taller_house_closes_the_step_over_the_lower_roof(self):
        for house, side, eave, lower in (("house", "west", 4.55, 6.55), ("merchant", "west", 5.20, 6.75)):
            gable = next(p for p in self.pieces("gable", house=house) if p["key"] == f"gable/{side}")
            low, high = box_of(gable)
            party = next(box_of(p) for p in self.pieces("base_course", house=house) if p["key"] == f"{side}/party")
            self.assertAlmostEqual(low[1], eave)
            self.assertAlmostEqual(party[1][1], eave)
            self.assertGreater(high[1], lower)


class Ways(Rows):
    def test_the_streets_keep_their_ways(self):
        rooms = {str(room.id): room for room in mapxml.rooms_of(paths.map_path())}
        for rid, ways in WAYS.items():
            self.assertEqual({way.dir: way.to for way in rooms[rid].exits if way.to}, {side: (to,) for side, to in ways.items()}, rid)

    def test_the_row_leaves_each_way_and_the_six_metres_of_the_alley_free(self):
        west, south, east, north = self.row["footprint"]
        alley = [v * CELL for v in town()["frames"][TOWN]["rooms"][ALLEY][:4]]
        low, high = alley[1], alley[1] + alley[3]
        self.assertAlmostEqual(high - low, 6.0)
        self.assertLessEqual(high, south)
        self.assertEqual((alley[0], alley[0] + alley[2]), (west, east))
        self.assertGreater(north, south)


class Owned(Rows):
    def judged(self, rid, side, walls, made=None, **changed):
        return wall_owners.WallOwners(made or town(), rows=[{**self.row, **changed}]).judge(rid, side, walls)

    def test_the_row_owns_what_the_ways_leave_of_each_side(self):
        for (rid, side), wall in FACES.items():
            found = self.judged(rid, side, [wall])
            self.assertEqual((found["verdict"], found["unowned"]), (wall_owners.OWNED, 0.0), rid)
            self.assertEqual({c.owner for c in found["claims"]}, {wall_owners.ROW})
            self.assertEqual((min(c.low for c in found["claims"]), max(c.high for c in found["claims"])), wall)

    def test_without_the_row_the_same_walls_have_no_owner(self):
        for (rid, side), wall in FACES.items():
            self.assertEqual(wall_owners.WallOwners(town()).judge(rid, side, [wall])["verdict"], wall_owners.NO_OWNER)
            self.assertEqual(self.judged(rid, side, [wall], houses=[])["verdict"], wall_owners.NO_OWNER)

    def test_the_long_face_is_owned_house_by_house(self):
        self.assertEqual([(c.low, c.high) for c in self.judged(ALLEY, "north", [(0.0, 24.0)])["claims"]], [(0.0, 7.0), (7.0, 15.0), (15.0, 24.0)])

    def test_the_way_beside_the_row_is_not_owned(self):
        for rid, side in ((LANE, "east"), (STREET, "west")):
            found = self.judged(rid, side, [(0.0, 16.0)])
            self.assertEqual((found["verdict"], found["unowned"]), (wall_owners.TOO_LONG, 6.0))

    def test_the_order_of_the_sides_changes_nothing(self):
        for faces in permutations(self.row["faces"]):
            for (rid, side), wall in FACES.items():
                self.assertEqual(self.judged(rid, side, [wall], faces=list(faces)), self.judged(rid, side, [wall]))

    def test_the_row_owns_no_other_side_place_or_line(self):
        self.assertEqual(self.judged(LANE, "west", [(6.0, 16.0)])["verdict"], wall_owners.NO_OWNER)
        self.assertEqual(self.judged(LANE, "east", [(6.0, 16.0)], made=town(frame="space:other"))["verdict"], wall_owners.NO_OWNER)
        self.assertEqual(self.judged(LANE, "east", [(6.0, 16.0)], made=town(lane=(40.0, -86.5, 0.5, 1.0)))["verdict"], wall_owners.NO_OWNER)
        self.assertEqual(self.judged(ALLEY, "north", [(0.0, 24.0)], made=town(alley=(41.0, -86.5, 1.5, 0.5)))["verdict"], wall_owners.NO_OWNER)

    def test_a_planned_house_on_a_whole_side_is_as_before(self):
        lots = {(LANE, "west"): {"frame": TOWN, "side": "west"}}
        for rows in ((), [self.row]):
            found = wall_owners.WallOwners(town(), lots, rows=rows).judge(LANE, "west", [(1.2, 14.8)])
            self.assertEqual((found["verdict"], [c.owner for c in found["claims"]]), (wall_owners.OWNED, [wall_owners.LOT]))


@unittest.skipUnless(BAKED, "no baked world here")
class Baked(Rows):
    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls.head, cls.rec, cls.rooms, cls.owners = house_walls_census.world_of(str(WORLD))

    def test_the_baked_streets_are_the_ones_the_row_was_drawn_for(self):
        for rid, row in town()["frames"][TOWN]["rooms"].items():
            self.assertEqual(self.owners.rows[rid][:7], row[:7])
            self.assertEqual(self.owners.frame_of[rid], TOWN)

    def test_the_row_replaces_exactly_the_walls_its_sides_have(self):
        laid = house_walls_census.walls(self.head, self.rec, self.owners)
        for face in self.row["faces"]:
            self.assertIn(face["edge"], self.head["edges"])
            low, high = FACES[(face["room"], face["side"])]
            pieces = laid[(face["room"], face["side"])]
            self.assertAlmostEqual(min(p[0] for p in pieces), low, delta=0.05)
            self.assertAlmostEqual(max(p[1] for p in pieces), high, delta=0.05)
            if face["edge"] in self.head["rests"]:
                start = wall_owners.line(self.owners.rows[face["room"]], face["side"])[0][1] - wall_owners.LATTICE
                self.assertEqual([(v - start) * CELL for v in self.head["rests"][face["edge"]]], [low, high])

    def test_no_room_and_no_other_planned_house_takes_the_lot(self):
        for plot in self.table.values():
            self.check_lot(*plot["footprint"])

    def check_lot(self, west, south, east, north):
        for rid, row in self.owners.rows.items():
            if self.owners.frame_of[rid] == TOWN and -1 <= row[4] <= 2:
                x, y, w, h = (v * CELL for v in row[:4])
                self.assertFalse(x < east and x + w > west and y < north and y + h > south, rid)
        plots = street_rows.read(ROOT / "data/house_kit/street_plots.json").values()
        self.assertEqual([plot for plot in plots if plot["frame"] == TOWN], [])

    def test_no_other_side_of_the_world_is_owned_by_a_row(self):
        owned = {(rid, side) for rid, row in self.owners.rows.items() for side in ("north", "east", "south", "west") if self.owners.row_planned(rid, side)}
        self.assertEqual(owned, ALL_FACES)

    def test_the_other_sides_are_judged_as_without_the_row(self):
        bare = copy.copy(self.owners)
        bare.street_rows = ()
        now, before = (house_walls_census.judged(self.head, self.rec, owners) for owners in (self.owners, bare))
        changed = {side for side in now if now[side] != before[side]}
        self.assertEqual(changed, {"%s %s" % face for face in ALL_FACES})
        self.assertEqual({now[side]["verdict"] for side in changed}, {wall_owners.OWNED})

    def test_the_sides_have_left_the_record_of_walls_without_an_owner(self):
        record = json.loads(RECORD.read_text(encoding="utf-8"))
        for side in ("%s %s" % face for face in ALL_FACES):
            self.assertNotIn(side, record["kept"])
            self.assertNotIn(side, record["sides"]["no_owner"])


@unittest.skipUnless(BAKED, "no baked world here")
class Small(Rows):
    def test_the_miniature_stands_on_the_same_lot_with_the_same_houses(self):
        from tools.house_lab import havens_halls, havens_small, street_row_small
        data = havens_small.load_havens_data(WORLD, "harlond")
        self.assertEqual({row["id"] for row in data["street_rows"]}, set(self.table))
        for row in data["street_rows"]:
            west, south, east, north = self.table[row["id"]]["footprint"]
            self.assertEqual(row["rect"], (west, -north, east, -south))
            self.assertEqual(row["houses"], drawn.plans()[row["id"]])
            shapes = street_row_small.far_shapes(havens_halls.HallPlace(row, [], data))
            bed = havens_small.rect_to_bed(data, row["rect"])
            for k, pick in ((0, min), (1, min), (2, max), (3, max)):
                self.assertAlmostEqual(pick(shape["rect"][k] for shape in shapes), bed[k])
            self.assertEqual([shape["top"] for shape in shapes], sorted(shape["top"] for shape in shapes))
        self.assertEqual(havens_small.load_havens_data(WORLD, "forlond")["street_rows"], [])


if __name__ == "__main__":
    unittest.main()
