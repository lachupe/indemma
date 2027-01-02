"""The open floors of the hand's rows (bake/open_floors.py, FEAT.924), on made-up rooms only."""
import json
import os
import re
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import open_floors, people_floor, play_zones
from bake.cave_shell import step
from bake.inputs import hand_layers
from bake.layout import baked_layout
from bake.shared import grid
from bake.shared.store import Store
from tests import test_people_floor

WEST, NORTH, EAST, SOUTH = range(4)
SIZES = ((64.0, 16.0), (40.0, 16.0), (24.0, 16.0))
ACROSS = open_floors.ROOM_ACROSS


def strip(low=-2.0, high=2.0, west=-8.0, east=8.0):
    return [[west, low], [west, high], [east, high], [east, low]]


def row(rooms=None, **own):
    return {"id": "OF.test", "place": "a made-up ledge", "body": open_floors.BODY, "reason": "test", "author": "test", "made": "2027-01-01",
            "rooms": {"mm:1": {"zone": {"polygon": strip()}}} if rooms is None else rooms} | own


def zoned(polygon, **own):
    return row({"mm:1": {"zone": {"polygon": polygon}} | own})


class RowTest(unittest.TestCase):
    def refused(self, given, *words):
        with self.assertRaises(hand_layers.HandLayerError) as caught:
            open_floors.hand_records([given] if isinstance(given, dict) else given)
        said = str(caught.exception)
        for word in ("OF.test", *words):
            self.assertIn(word, said)

    def test_a_good_row_gives_its_outline_in_one_winding(self):
        for polygon in (strip(), strip()[::-1]):
            record = open_floors.hand_records([zoned(polygon, note="why")])["mm:1"]
            self.assertGreater(play_zones.area2(record["zone"]), 0)
            self.assertEqual(sorted(record["zone"]), sorted(map(tuple, strip())))

    def test_no_rows_give_no_records(self):
        self.assertEqual(open_floors.hand_records([]), {})

    def test_an_unknown_key_is_refused_at_every_level(self):
        self.refused(row(scale=0.5), "'scale'")
        self.refused(zoned(strip(), dressing="none"), "mm:1", "'dressing'")
        self.refused(zoned(strip(), stand=[0.0, 0.0]), "mm:1", "'stand'")
        self.refused(row({"mm:1": {"zone": {"polygon": strip(), "turn": 30}}}), "mm:1", "'turn'")
        self.refused(row({"mm:1": {"zone": {"rect": {"at": [0, 0], "size": [4, 4]}}}}), "mm:1", "'rect'")

    def test_a_row_without_provenance_rooms_or_a_zone_is_refused(self):
        for field in ("reason", "author", "made"):
            self.refused(row(**{field: ""}), "no reason, author or made")
        self.refused(row({}), "names no room")
        self.refused(row({"mm:1": {"zone": [strip()]}}), "mm:1", "the zone is no")
        self.refused(row({"mm:1": {}}), "mm:1", "no zone polygon")

    def test_the_line_must_be_drawn_for_the_largest_body(self):
        self.refused(row(body=open_floors.BODY / 2), "drawn for a body")
        for body in (None, "0.6", True, float("nan")):
            self.refused(row(body=body), "no body radius")
        self.assertTrue(open_floors.hand_records([row(body=open_floors.BODY * 2)]))

    def test_an_outline_that_cannot_be_a_floor_is_refused(self):
        bad = {"crosses itself": [[0, 0], [2, 2], [2, 0], [0, 3]], "no area": [[-3, 0], [0, 0], [3, 0]], "out of the room": strip(east=8.5),
               "touches itself": [[-4, -4], [0, 0], [4, -4], [4, 4], [0, 0], [-4, 4]], "[x, z] numbers": [[0, 0], [1, "a"], [2, 2]]}
        for why, polygon in bad.items():
            with self.subTest(why=why):
                self.refused(zoned(polygon), "mm:1", why)

    def test_a_room_in_two_rows_is_refused(self):
        self.refused([row(), row(id="OF.test2")], "mm:1", "is in row OF.test too")


def placed(rid, size, polygon, west_edge=0.0, south_edge=0.0, sides=(), beside=None, **own):
    record = open_floors.hand_records([zoned(polygon)])["mm:1"]
    centre = ((west_edge + size[0] / 2) / grid.CELL_UNITS, (south_edge + size[1] / 2) / grid.CELL_UNITS)
    return open_floors.OpenRoom(**({"id": rid, "row": "OF." + rid, "zone": record["zone"], "stand": play_zones.centroid(record["zone"]), "frame": "", "centre": centre,
                                    "size": size, "sides": set(sides), "bridge": False,
                                    "beside": [[to for at, to in (sides if beside is None else beside) if at == side] for side in range(4)]} | own))


def pair(size_a, polygon_a, size_b, polygon_b, gap=0.0, **own):
    return [placed("1", size_a, polygon_a, sides={(EAST, "2")}), placed("2", size_b, polygon_b, size_a[0] + gap, sides={(WEST, "1")}, **own)]


def joined(placed_rooms, known=(0, 1), beside=True):
    return [room._replace(sides=room.sides if at in known else set(), beside=room.beside if beside else [[], [], [], []])
            for at, room in enumerate(placed_rooms)]


class PlacedTest(unittest.TestCase):
    def one_fault(self, rooms, *words, zoned_rooms=()):
        found = open_floors.faults(rooms, set(zoned_rooms))
        self.assertEqual(len(found), 1, found)
        for word in words:
            self.assertIn(word, found[0])
        with self.assertRaises(hand_layers.HandLayerError):
            open_floors.check(rooms, set(zoned_rooms))

    def test_rooms_of_every_size_meet_where_their_openings_share_a_stretch(self):
        for size_a in SIZES:
            for size_b in SIZES:
                with self.subTest(a=size_a, b=size_b):
                    rooms = pair(size_a, strip(-2, 2), size_b, strip(-1, 5))
                    self.assertEqual(open_floors.faults(rooms, set()), [])
                    self.assertAlmostEqual(open_floors.meeting(rooms[0], EAST, rooms[1]).shared, 3.0)

    def test_the_stretch_is_measured_in_map_units_along_a_long_side(self):
        for size in SIZES:
            with self.subTest(size=size):
                gap = [[-1, -8], [-1, 8], [1, 8], [1, -8]]
                south = placed("1", size, gap, sides={(NORTH, "2")})
                north = placed("2", size, gap, south_edge=size[1])
                self.assertEqual(open_floors.faults([south, north], set()), [])
                a, side, b = open_floors.joins([south, north])[0]
                self.assertAlmostEqual(open_floors.meeting(a, side, b).shared, 2 * size[0] / ACROSS)

    def test_openings_beside_each_other_do_not_meet(self):
        for size in SIZES:
            with self.subTest(size=size):
                self.one_fault(pair(size, strip(-6, -1), SIZES[0], strip(1, 6)), "OF.1", "room 1", "room 2", "do not meet", "2.00 map units")

    def test_rooms_whose_sides_lie_apart_do_not_meet(self):
        self.one_fault(pair(SIZES[1], strip(), SIZES[2], strip(), gap=4.0), "do not meet", "4.00 map units")

    def test_a_floor_that_ends_before_the_side_has_no_opening(self):
        self.one_fault(pair(SIZES[1], strip(east=6.0), SIZES[2], strip()), "no opening", "east side of room 1")
        self.one_fault(pair(SIZES[1], strip(), SIZES[2], strip(west=-6.0)), "no opening", "west side of room 2")

    def test_an_opening_a_body_cannot_enter_is_too_narrow(self):
        self.one_fault(pair(SIZES[1], strip(-3, 0), SIZES[2], strip(-0.005, 3)), "too narrow")

    def test_an_exit_known_from_one_room_only_is_checked_once(self):
        rooms = pair(SIZES[0], strip(-6, -1), SIZES[1], strip(1, 6))
        for known in ((0,), (1,), (0, 1)):
            with self.subTest(known=known):
                self.one_fault(joined(rooms, known), "do not meet")

    def test_rooms_without_an_exit_between_them_or_in_another_frame_are_not_compared(self):
        rooms = pair(SIZES[0], strip(-6, -1), SIZES[1], strip(1, 6))
        self.assertEqual(open_floors.faults([room._replace(sides=set()) for room in rooms], set()), [])
        self.assertEqual(open_floors.faults([rooms[0], rooms[1]._replace(frame="cave")], set()), [])

    def test_rooms_the_layout_does_not_name_beside_each_other_are_not_compared(self):
        for gap in (0.0, 16.0):
            with self.subTest(gap=gap):
                self.assertEqual(open_floors.faults(joined(pair(SIZES[0], strip(-6, -1), SIZES[1], strip(1, 6), gap=gap), beside=False), set()), [])

    def test_the_body_the_line_is_drawn_for_is_the_games(self):
        with open(os.path.join(ROOT, "src", "runtime", "rooms", "prop_slots.gd"), encoding="utf-8") as handle:
            said = re.search(r"^const BODY_CLEARANCE: float = ([0-9.]+)$", handle.read(), re.M)
        self.assertEqual(open_floors.BODY, float(said.group(1)))

    def test_a_play_zone_a_bridge_or_a_stand_point_outside_is_refused(self):
        room = placed("1", SIZES[0], strip())
        self.one_fault([room], "OF.1", "room 1", "play zone", zoned_rooms=["1"])
        self.one_fault([room._replace(bridge=True)], "OF.1", "room 1", "bridge")
        self.one_fault([room._replace(stand=(0.0, 5.0))], "OF.1", "room 1", "stand point")


class StepTest(unittest.TestCase):
    TINY = test_people_floor.WriterTest

    def written(self, rows, play=(), entry=None, pieces=(), neighbours=None):
        layer = {"play_zones": [], "open_floors": rows} if rows is not None else {"play_zones": []}
        said = []
        with tempfile.TemporaryDirectory() as folder:
            store_file = os.path.join(folder, "pieces.sqlite")
            self.TINY("tiny_world").tiny_world(store_file, neighbours=neighbours)
            with open(os.path.join(folder, play_zones.CAVE_FILE), "w", encoding="utf-8") as handle:
                json.dump({"rooms": {str(rid): {"scale": 1.0, "zone": {"disc": {"at": [0.0, 0.0]}}, "why": "test"} for rid in play}}, handle)
            with mock.patch.object(hand_layers, "read", return_value={"play_zones": []}), mock.patch.object(step, "verify", return_value=""):
                step.zoned(folder, store_file, said.append)
            said.clear()
            store = Store(store_file)
            try:
                with store.tx() as tx:
                    for kind, key, value in (*pieces, *([("entry", *entry)] if entry else [])):
                        tx.put(kind, key, value, "test")
            finally:
                store.close()
            with mock.patch.object(hand_layers, "read", return_value=layer):
                people_floor.write(folder, store_file, said.append)
            out = {}
            for name in (people_floor.FILE, "people_floors.var"):
                with open(os.path.join(folder, name), "rb") as handle:
                    out[name] = handle.read()
        return out, said

    def rooms(self, *given, **named):
        return json.loads(self.written(*given, **named)[0][people_floor.FILE])["rooms"]

    def key(self, rid):
        return "mm:%d" % rid

    def row(self, rid, **own):
        return row({self.key(rid): {"zone": {"polygon": strip()}} | own})

    def test_no_row_leaves_the_files_and_the_words_as_they_were(self):
        bare = self.written(None)
        self.assertEqual(self.written([]), bare)
        self.assertNotIn(b"open", bare[0][people_floor.FILE])

    def test_the_row_replaces_the_measured_floor_and_leaves_every_other_room(self):
        before, after = self.rooms([]), self.rooms([self.row(self.TINY.FIELD)])
        self.assertEqual(list(after), list(before))
        self.assertEqual(after[str(self.TINY.FIELD)], {"zone": [[-8.0, -2.0], [-8.0, 2.0], [8.0, 2.0], [8.0, -2.0]], "open": True})

    def test_an_indoor_or_water_room_gets_its_row_too(self):
        for rid in (self.TINY.INDOOR, self.TINY.WATER):
            with self.subTest(rid=rid):
                rooms = self.rooms([self.row(rid)])
                self.assertEqual(rooms[str(rid)]["open"], True)
                self.assertNotIn("open", rooms[str(self.TINY.FIELD)])

    def test_the_step_refuses_a_bridge_a_play_zone_and_a_room_the_map_has_not(self):
        for rid, play, why in ((self.TINY.BRIDGE, (), "bridge"), (self.TINY.INDOOR, (self.TINY.INDOOR,), "play zone"), (99, (), "no room of this map")):
            with self.subTest(why=why), self.assertRaisesRegex(hand_layers.HandLayerError, why):
                self.written([self.row(rid)], play=play)

    def test_the_step_refuses_two_joined_rooms_whose_openings_do_not_meet(self):
        one, two = str(self.TINY.FIELD), str(self.TINY.ZONED)
        facts = [{"id": int(rid), "indoor": False, "bridge": False, "sides": {"found": [{"targets": [int(to)] if side == at else []} for side in range(4)], "hidden": []}}
                 for rid, at, to in ((one, EAST, two), (two, WEST, one))]
        pieces = [("room_fact", one, facts[0]), ("room_fact", two, facts[1]), ("room.pm", two, {"x": 2, "y": 2, "z": 0, "terrain": "FIELD"})]
        beside = {one: [[], [], [two], []], two: [[one], [], [], []]}
        meets, misses = strip(-2, 2), [[-8, 5], [-8, 7], [0, 7], [0, 2], [8, 2], [8, -2], [-2, -2], [-2, 5]]
        for polygon, neighbours, why in ((meets, beside, ""), (misses, beside, "do not meet"), (misses, None, "")):
            rows = [row({self.key(self.TINY.FIELD): {"zone": {"polygon": strip()}}, self.key(self.TINY.ZONED): {"zone": {"polygon": polygon}}})]
            with self.subTest(why=why, beside=neighbours is not None):
                if why:
                    with self.assertRaisesRegex(hand_layers.HandLayerError, why):
                        self.written(rows, pieces=pieces, neighbours=neighbours)
                else:
                    self.assertTrue(self.rooms(rows, pieces=pieces, neighbours=neighbours)[two]["open"])

    def test_a_room_that_lost_its_play_zone_loses_its_piece(self):
        with tempfile.TemporaryDirectory() as folder:
            store_file = os.path.join(folder, "pieces.sqlite")
            for rooms in ({"1": {"source": "hand"}, "2": {"source": "cave"}}, {"2": {"source": "cave"}}):
                play_zones.put(store_file, {"rooms": rooms})
                store = Store(store_file, create=False)
                try:
                    self.assertEqual(store.reader().all(play_zones.KIND), {rid: rec["source"] for rid, rec in rooms.items()})
                finally:
                    store.close()

    def test_the_hands_player_spot_else_the_middle_must_lie_on_the_floor(self):
        entry = (people_floor.input_view.LAYOUT_ROOM + str(self.TINY.FIELD), {"place": {"spot:player": {"at": [0.0, 6.0]}}})
        middle, beside = self.row(self.TINY.FIELD), self.row(self.TINY.FIELD, zone={"polygon": strip(-7, -5)})
        for given, spot in ((middle, entry), (beside, None)):
            with self.subTest(spot=spot), self.assertRaisesRegex(hand_layers.HandLayerError, "stand point"):
                self.written([given], entry=spot)
        for given, spot in ((middle, None), (beside, entry)):
            with self.subTest(spot=spot):
                self.assertTrue(self.rooms([given], entry=spot)[str(self.TINY.FIELD)]["open"])


class LayoutContract(unittest.TestCase):
    def test_the_step_reads_the_size_the_room_is_drawn_at(self):
        for cells in ((4.0, 1.0), (2.5, 1.0), (1.5, 1.0)):
            with self.subTest(cells=cells), tempfile.TemporaryDirectory() as folder:
                store_file = os.path.join(folder, "pieces.sqlite")
                test_people_floor.WriterTest("tiny_world").tiny_world(store_file, cells)
                store = Store(store_file, create=False)
                try:
                    laid = people_floor.Laid(baked_layout.read(store.reader(), people_floor.LAYOUT_FIELDS))
                    size = people_floor.drawn_room(laid, store.reader(), "1", {"x": 1, "y": 2, "z": 0})[1]
                finally:
                    store.close()
                self.assertEqual(size, tuple(side * grid.CELL_UNITS for side in cells))


if __name__ == "__main__":
    unittest.main()
