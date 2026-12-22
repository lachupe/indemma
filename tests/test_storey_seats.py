"""FIX.1354: a stacked room stands a storey off the final floor of the room under it (bake/land/story.py seat_storeys()), seated by the story and
again by the planes stage (reseat_storeys()); the second seating reaches no planes tile's key. Made-up rooms, no map.

    python3 -m unittest tests.test_storey_seats
"""
import copy
import json
import os
import sys
import tempfile
import types
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.land import story  # noqa: E402
from bake.planes import planes_keep  # noqa: E402
from bake.planes.planes_context import PlanesContext, WorldKeep  # noqa: E402
from bake.planes.planes_faces_stage import earlier_near  # noqa: E402
from bake.shared import count_bands, game_file, godot_variant  # noqa: E402
from bake.shared import store as store_mod  # noqa: E402
from bake.shared.grid import FINE, LEVEL_HEIGHT  # noqa: E402
from bake.verification import checks  # noqa: E402
from tests import plane_tiles_sample  # noqa: E402

BOX = {"west": 0, "north": 70, "east": 210, "south": 0}
SHAPE = (71 * FINE, 211 * FINE)
TILES = [(0, 69, 0, 69), (70, 139, 0, 69), (140, 209, 0, 69)]
BED = 2.0


def room(x, y, z=0, terrain="FIELD", exits=()):
    return {"name": "A Field", "desc": "", "x": x, "y": y, "z": z, "terrain": terrain, "exits": [(way, [to], "") for way, to in exits]}


def finished_document(rooms, floors, fixed=None):
    fixed = {i: {"floor": f} for i, f in (fixed or {}).items()}
    decided = {"storeys": {i: {"storey": r["z"], "was": r["z"], "reason": "stacked", "origin": "rule"} for i, r in rooms.items() if r["z"]}}
    with tempfile.TemporaryDirectory() as folder:
        path = os.path.join(folder, "heights_hand.json")
        with open(path, "w") as handle:
            json.dump({"statements": []}, handle)
        tale = story.story_begin(rooms, set(rooms), set(), hand_path=path, decided=decided)
        done = story.story_finish(tale, rooms, np.full(SHAPE, BED, np.float32), {i: {"floor": f} for i, f in floors.items()}, BOX, fixed)
        document = {"rooms": {i: {"floor": f} for i, f in floors.items()}, "fixed": copy.deepcopy(fixed)}
        story.story_document(document, tale, done)
    return json.loads(json.dumps(document))


def floor_of(document, i):
    return document["rooms"][i]["floor"]


class Seats(unittest.TestCase):
    def test_a_room_over_a_lifted_one_stands_a_storey_over_its_floor(self):
        got = finished_document({"1": room(5, 5), "2": room(5, 5, 1)}, {"1": BED + 9.0})
        self.assertAlmostEqual(floor_of(got, "2"), BED + 9.0 + LEVEL_HEIGHT, 3)

    def test_a_later_pass_moving_the_lower_room_takes_the_stacked_one_along(self):
        got = finished_document({"1": room(5, 5), "2": room(5, 5, 1), "3": room(8, 5), "4": room(8, 5, -1)}, {"1": 4.0, "3": 4.0})
        got["rooms"]["1"]["floor"] += 3.4
        got["rooms"]["3"]["floor"] -= 1.2
        self.assertEqual(set(story.reseat_storeys(got)), {"2", "4"})
        self.assertAlmostEqual(floor_of(got, "2"), 7.4 + LEVEL_HEIGHT, 3)
        self.assertAlmostEqual(floor_of(got, "4"), 2.8 - LEVEL_HEIGHT, 3)

    def test_a_second_storey_stands_on_the_first_a_way_has_raised(self):
        rooms = {"1": room(5, 5), "2": room(5, 5, 1, exits=[("down", "4")]), "3": room(5, 5, 2), "4": room(6, 5)}
        got = finished_document(rooms, {"1": 1.0, "4": 7.0})
        self.assertGreater(floor_of(got, "2"), 7.0)
        self.assertAlmostEqual(floor_of(got, "3") - floor_of(got, "2"), LEVEL_HEIGHT, 3)

    def test_the_highest_floor_carries_a_room_over_and_the_lowest_one_under(self):
        rooms = {"1": room(5, 5), "2": room(6, 5), "3": dict(room(5, 5, 1), rect=(4.5, 4.5, 2.0, 1.0)), "4": dict(room(5, 5, -1), rect=(4.5, 4.5, 2.0, 1.0))}
        seats = story.storey_seats({"storeys": {"3": {"storey": 1}, "4": {"storey": -1}}, "links": [], "world": set(rooms)}, rooms, dict.fromkeys(rooms, 0.0))
        self.assertEqual(seats["over"], {"3": ["1", "2"], "4": ["1", "2"]})
        floors = {"1": 3.0, "2": 5.0, "3": 0.0, "4": 0.0}
        story.seat_storeys(floors, {"3": 1, "4": -1}, seats)
        self.assertEqual((floors["3"], floors["4"]), (5.0 + LEVEL_HEIGHT, 3.0 - LEVEL_HEIGHT))

    def test_a_deck_carries_at_its_floor(self):
        got = finished_document({"1": room(5, 5), "2": room(5, 5, 1)}, {}, fixed={"1": 6.0})
        self.assertAlmostEqual(floor_of(got, "2"), 6.0 + LEVEL_HEIGHT, 3)
        got["fixed"]["1"]["floor"] = 6.5
        story.reseat_storeys(got)
        self.assertAlmostEqual(floor_of(got, "2"), 6.5 + LEVEL_HEIGHT, 3)

    def test_over_water_a_room_stands_on_its_level_but_for_one_whose_way_down_leads_into_it(self):
        level = BED + 1.0
        rooms = {"1": room(5, 5, terrain="WATER"), "2": room(5, 5, 1), "3": room(8, 5, terrain="WATER"), "4": room(8, 5, 1, exits=[("down", "3")])}
        got = finished_document(rooms, {"1": level, "3": level})
        self.assertAlmostEqual(floor_of(got, "2"), level + LEVEL_HEIGHT, 3)
        self.assertAlmostEqual(floor_of(got, "4"), BED + LEVEL_HEIGHT, 3)
        story.reseat_storeys(got)
        self.assertAlmostEqual(floor_of(got, "4"), BED + LEVEL_HEIGHT, 3)

    def test_a_room_under_the_water_hangs_from_its_level(self):
        got = finished_document({"1": room(5, 5, terrain="WATER"), "2": room(5, 5, -1, exits=[("up", "1")])}, {"1": 6.0})
        self.assertAlmostEqual(floor_of(got, "2"), 6.0 - LEVEL_HEIGHT, 3)

    def test_a_room_with_none_under_it_keeps_the_storys_height(self):
        got = finished_document({"1": room(5, 5), "2": room(9, 9, 1)}, {"1": 4.0})
        self.assertAlmostEqual(floor_of(got, "2"), BED + LEVEL_HEIGHT, 3)
        got["rooms"]["1"]["floor"] = 9.0
        self.assertEqual(story.reseat_storeys(got), {})

    def test_seating_again_changes_nothing(self):
        rooms = {"1": room(5, 5), "2": room(5, 5, 1, exits=[("down", "4")]), "3": room(5, 5, 2), "4": room(6, 5)}
        got = finished_document(rooms, {"1": 1.0, "4": 7.0})
        got["rooms"]["1"]["floor"] = 2.0
        got["rooms"]["4"]["floor"] = 8.0
        story.reseat_storeys(got)
        once = copy.deepcopy(got)
        self.assertEqual(story.reseat_storeys(got), {})
        self.assertEqual(got, once)

    def test_a_way_past_the_cap_is_told_again_on_the_final_floors(self):
        rooms = {"1": room(5, 5), "2": room(5, 5, 1, exits=[("down", "4")]), "4": room(6, 5)}
        got = finished_document(rooms, {"1": 1.0, "4": 3.0})
        self.assertEqual([r for r in got["unmet"] if r["why"] == story.STOREY_CAP_WHY], [])
        got["rooms"]["4"]["floor"] = 60.0
        story.reseat_storeys(got)
        rows = [r for r in got["unmet"] if r["why"] == story.STOREY_CAP_WHY]
        self.assertEqual([(r["a"], r["b"], r["dir"]) for r in rows], [("2", "4", "down")])
        self.assertAlmostEqual(floor_of(got, "2"), 1.0 + LEVEL_HEIGHT + story.STORY_CAP, 3)
        self.assertEqual(got["story"]["unmet"], len(got["unmet"]))
        got["rooms"]["4"]["floor"] = 3.0
        story.reseat_storeys(got)
        self.assertEqual([r for r in got["unmet"] if r["why"] == story.STOREY_CAP_WHY], [])

    def test_only_rows_off_storey_0_move(self):
        got = finished_document({"1": room(5, 5), "2": room(5, 5, 1), "3": room(6, 5)}, {"1": 4.0, "3": 5.0})
        got["rooms"]["1"]["floor"] = 8.0
        before = copy.deepcopy(got)
        story.reseat_storeys(got)
        for i in ("1", "3"):
            self.assertEqual(got["rooms"][i], before["rooms"][i])
        self.assertEqual(got["fixed"], before["fixed"])

    def test_the_twin_holds_the_seats(self):
        got = finished_document({"1": room(5, 5), "2": room(5, 5, 1, exits=[("down", "1")])}, {"1": 4.0})
        self.assertEqual(godot_variant.whole_numbers(game_file.read_bytes(godot_variant.file_bytes(got)))["storey_seats"], got["storey_seats"])


class ReadBack(unittest.TestCase):
    def seen(self, document):
        held, faults = checks.storey_seat_faults(document)
        return held, len(faults)

    def test_a_room_left_behind_by_the_floor_under_it_is_a_fault(self):
        got = finished_document({"1": room(5, 5), "2": room(5, 5, 1, exits=[("down", "1")])}, {"1": 4.0})
        self.assertEqual(self.seen(got), (1, 0))
        for by in (3.4, -1.1):
            moved = copy.deepcopy(got)
            moved["rooms"]["1"]["floor"] += by
            self.assertEqual(self.seen(moved), (0, 1))
            story.reseat_storeys(moved)
            self.assertEqual(self.seen(moved), (1, 0))

    def test_a_room_a_way_moved_holds(self):
        rooms = {"1": room(5, 5), "2": room(5, 5, 1, exits=[("down", "4")]), "4": room(6, 5)}
        self.assertEqual(self.seen(finished_document(rooms, {"1": 1.0, "4": 7.0})), (1, 0))

    def test_the_check_is_declared(self):
        self.assertIn("storey_seats", count_bands.load()["rule"])


class Keys(unittest.TestCase):
    def setUp(self):
        self.rooms = {"1": room(10, 10), "2": room(10, 10, 1), "3": room(180, 10)}
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.world = os.path.join(self.tmp.name, "world")
        os.makedirs(self.world)
        self.store = store_mod.Store(os.path.join(self.tmp.name, "p.sqlite"))
        self.addCleanup(self.store.close)
        self.dump("world.json", {"height_fine": {"height": SHAPE[0], "width": SHAPE[1]}, "box": BOX})
        self.dump("water.json", {"reaches": [], "rooms": {}})
        self.runs = 0

    def dump(self, name, document):
        with open(os.path.join(self.world, name), "w") as handle:
            json.dump(document, handle)

    def planes(self):
        self.runs += 1
        pc = PlanesContext(world=self.world, world_out=None, out=self.tmp.name, mapxml="", keep=WorldKeep(self.world))
        pc.global_planes.update({"1": (7.4, 0.0, 0.0), "3": (2.0, 0.0, 0.0)})
        coarse = np.zeros((SHAPE[0] // 4, SHAPE[1] // 4), np.float32)
        rects = {i: {"rect": (r["x"] - 0.5, r["y"] - 0.5, 1.0, 1.0)} for i, r in self.rooms.items()}
        kept = planes_keep.PieceKeep("planes.land", os.path.join(self.tmp.name, "s%d" % self.runs), TILES, BOX, lambda line: None, pc,
                                     {"map": rects, "coarse": coarse, "box": BOX}, {}, self.world, {"up_land": types.SimpleNamespace(coarse=coarse)},
                                     (np.zeros(SHAPE, "<f2"), {}, np.zeros(1, np.float32), np.zeros((0, 4), "<i4")),
                                     earlier_near(TILES, planes_keep.READ_CELLS), store=self.store)
        solved = set()
        for k in range(len(TILES)):
            if kept.replay(k) is None:
                solved.add(k)
                kept.save(k, ("solved", {"k": k}, plane_tiles_sample.blank(TILES[k], BOX)))
            kept.committed(k)
        kept.finish({})
        with open(os.path.join(self.world, "heights.json")) as handle:
            document = json.load(handle)
        document["rooms"]["1"]["floor"] = 7.4
        seated = story.reseat_storeys(document)
        self.dump("heights.json", document)
        return solved, seated

    def bake(self):
        self.dump("heights.json", finished_document(self.rooms, {"1": 4.0, "3": 2.0}))
        return self.planes()

    def test_a_second_bake_with_nothing_changed_replays_every_tile(self):
        solved, seated = self.bake()
        self.assertEqual(solved, set(range(len(TILES))))
        self.assertEqual(set(seated), {"2"})
        self.assertEqual(self.bake(), (set(), seated))

    def test_the_reseated_rows_would_wake_their_tile_if_a_bake_keyed_them(self):
        self.bake()
        solved, _seated = self.planes()
        self.assertEqual(solved, {0})


if __name__ == "__main__":
    unittest.main()
