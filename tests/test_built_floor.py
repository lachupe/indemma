import collections
import gzip
import itertools
import json
import math
import os
import random
import sys
import types
import unittest
import zlib
from unittest import mock

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake.layout import land_layout
from bake.layout_py import built_floor, elevation_read, ground_records, map_elevation, terrain_facts
from bake.layout_py.godot_values import PackedFloat32Array
from bake.room_rules.side_records import frame_rect
from bake.shared import game_file, grid
from bake.shared import relief_height as rh
from bake.side_pieces import side_compose, side_frames, side_pieces_file, wall_cover
from bake.ways import way_encode, way_heights, way_records
from tests.old_bake_support import needs_bake
from tests.test_layout_ground import made, room, view_of

WAYS = (("east", 1, 0), ("west", -1, 0), ("north", 0, 1), ("south", 0, -1))


def laid(rooms, elevation, looks=None):
    catalogue, overlay, layout = made(rooms, elevation=elevation)
    overlay.props["data"]["rooms"].update(looks or {})
    catalogue.meta["place_people"] = {"rooms": {}}
    catalogue.props.update({name: {} for name in ("rock_floors", "open_skies", "laid_floors", "dry_rooms")})
    return view_of(catalogue, overlay, layout), layout


def records(view, layout, shapes):
    grounds = ground_records.Grounds(types.SimpleNamespace(catalogue=view), layout)
    grounds.shapes.update({rid: (PackedFloat32Array(shape), []) for rid, shape in shapes.items()})
    return grounds


def pair(first, second, gap, joined=True):
    ways = ({"east": "b"}, {"west": "a"}) if joined else ({}, {})
    return laid({"a": room("a", 0, 0, first, ways[0]), "b": room("b", 1, 0, second, ways[1])}, {"b": gap})


def relief(view, layout, rid):
    return terrain_facts.relief_of(view, layout, rid, False)


def height(view, layout, rid, x, z):
    return rh.drawn_height(relief(view, layout, rid), [], (x, z)) + map_elevation.room_floor(layout, rid)


class Rule(unittest.TestCase):
    def built(self, terrain, look=None):
        view, _ = laid({"a": room("a", 0, 0, terrain)}, {}, {"a": look} if look else None)
        return built_floor.built(view, "a")

    def test_a_room_indoors_with_worked_walls_is_built(self):
        self.assertTrue(self.built("INDOORS"))

    def test_land_and_water_are_not_built(self):
        for terrain in ("FIELD", "HILLS", "ROAD", "CITY", "WATER", "UNDERWATER"):
            self.assertFalse(self.built(terrain), terrain)

    def test_natural_masonry_is_built_only_with_a_stated_floor(self):
        self.assertFalse(self.built("CAVERN", {"masonry": "natural"}))
        self.assertTrue(self.built("CAVERN", {"masonry": "natural", "materials": {"floor": "flagstones"}}))


class Shape(unittest.TestCase):
    def test_the_higher_built_room_is_level_to_the_line(self):
        for gap in (0.5, 2.3, 4.6):
            view, layout = pair("INDOORS", "INDOORS", gap)
            for at in ((-8.0, 0.0), (-7.0, 3.0), (-8.0, -8.0), (-3.5, 7.9), (0.0, 0.0)):
                self.assertAlmostEqual(height(view, layout, "b", *at), gap, places=5)

    def test_the_lower_room_carries_the_whole_gap_in_a_straight_ramp(self):
        view, layout = pair("INDOORS", "INDOORS", 2.0)
        heights = [height(view, layout, "a", x, 0.0) for x in (0.0, 4.0, 5.0, 6.0, 7.0, 8.0)]
        for found, wanted in zip(heights, (0.0, 0.0, 0.5, 1.0, 1.5, 2.0), strict=True):
            self.assertAlmostEqual(found, wanted, places=5)
        self.assertAlmostEqual(height(view, layout, "a", 6.0, 3.0), 1.0, places=5)
        self.assertAlmostEqual(height(view, layout, "a", 6.0, 4.0), 0.0, places=5)

    def test_a_ramp_leaves_the_middle_level(self):
        view, layout = pair("INDOORS", "INDOORS", 9.0)
        for at in ((3.0, 0.0), (0.0, 3.0), (-3.0, -3.0)):
            self.assertAlmostEqual(height(view, layout, "a", *at), 0.0, places=5)

    def test_no_ramp_where_no_way_leads(self):
        view, layout = pair("INDOORS", "INDOORS", 2.0, joined=False)
        for x in (4.0, 6.0, 7.0):
            self.assertAlmostEqual(height(view, layout, "a", x, 0.0), 0.0, places=5)

    def test_both_rooms_give_one_height_at_the_line(self):
        for first in ("INDOORS", "FIELD"):
            for second in ("INDOORS", "FIELD"):
                for gap in (-3.0, 1.2, 4.6):
                    view, layout = pair(first, second, gap)
                    for k in range(33):
                        z = -8.0 + k * 0.5
                        self.assertAlmostEqual(height(view, layout, "a", 8.0, z), height(view, layout, "b", -8.0, z), places=4,
                                               msg="%s %s %s at %s" % (first, second, gap, z))

    def test_joined_rooms_of_all_kinds_and_heights_meet(self):
        self.all_meet()

    def test_rooms_of_odd_sizes_meet_by_the_same_rule(self):
        with mock.patch.object(elevation_read, "by_cell", return_value=False):
            self.all_meet()

    def all_meet(self):
        dice = random.Random(3)
        for _ in range(25):
            rooms, steps = {}, {}
            for x, y in itertools.product(range(3), range(3)):
                ways = {way: "%d%d" % (x + dx, y + dy) for way, dx, dy in WAYS if 0 <= x + dx < 3 and 0 <= y + dy < 3}
                rid = "%d%d" % (x, y)
                rooms[rid] = room(rid, x, y, dice.choice(("INDOORS", "INDOORS", "FIELD")), ways)
                steps[rid] = dice.choice((0.4, 0.4, 1.2, 2.3, 4.6))
            view, layout = laid(rooms, steps)
            for x, y in itertools.product(range(2), range(3)):
                for k in range(17):
                    self.assertAlmostEqual(height(view, layout, "%d%d" % (x, y), 8.0, k - 8.0),
                                           height(view, layout, "%d%d" % (x + 1, y), -8.0, k - 8.0), places=4)
                    self.assertAlmostEqual(height(view, layout, "%d%d" % (y, x), k - 8.0, -8.0),
                                           height(view, layout, "%d%d" % (y, x + 1), k - 8.0, 8.0), places=4)

    def test_a_built_floor_is_level_inside_its_walls_over_lower_neighbours(self):
        rooms = {"a": room("a", 0, 0, "INDOORS", {"east": "b", "south": "c"}), "b": room("b", 1, 0, "INDOORS", {"west": "a"}),
                 "c": room("c", 0, -1, "FIELD", {"north": "a"})}
        view, layout = laid(rooms, {"b": -2.3, "c": -4.6})
        for x, z in itertools.product(range(-8, 9), range(-8, 9)):
            self.assertAlmostEqual(height(view, layout, "a", x, z), 0.0, places=5)

    def test_natural_ground_keeps_its_curve(self):
        view, layout = pair("FIELD", "FIELD", 2.0)
        row = relief(view, layout, "a")
        self.assertFalse(rh.built_floor(row))
        self.assertEqual(len(row), rh.LIFT_AT + 10)
        self.assertAlmostEqual(height(view, layout, "a", 8.0, 0.0), 1.0, places=5)
        self.assertGreater(height(view, layout, "a", 5.0, 0.0), 0.1)

    def test_a_lower_corner_alone_bends_no_built_floor(self):
        rooms = {"a": room("a", 0, 0, "INDOORS", {"east": "b"}), "b": room("b", 1, 0, "INDOORS", {"west": "a", "south": "d"}),
                 "d": room("d", 1, -1, "INDOORS", {"north": "b"})}
        view, layout = laid(rooms, {"d": -3.0})
        for rid in ("a", "b"):
            for x in range(-8, 9):
                for z in range(-8, 9):
                    self.assertAlmostEqual(height(view, layout, rid, x, z), 0.0, places=5)

    def test_a_neighbour_that_holds_its_level_takes_only_the_last_unit(self):
        view, layout = pair("INDOORS", "INDOORS", -4.6)
        view.state.meta["cave_shells"] = {"b": True}
        self.assertAlmostEqual(height(view, layout, "a", 7.0, 0.0), 0.0, places=5)
        self.assertAlmostEqual(height(view, layout, "a", 8.0, 0.0), -4.6, places=5)
        self.assertTrue(all(math.isfinite(value) for value in relief(view, layout, "a")))


class SecretSide(unittest.TestCase):
    """A secret side stands as a closed one until its way is found; the found relief carries the whole gap in its ramp."""

    GAPS = (0.5, 2.3, 4.6)

    def secret(self, first, second, gap, marked="a"):
        view, layout = pair(first, second, gap)
        for entry in view.rooms[marked]["exits"].values():
            entry.update(flags=["EXIT", "DOOR"], door_flags=["HIDDEN"])
        return view, layout

    def found_height(self, view, layout, x, z):
        return rh.drawn_height(terrain_facts.found_relief(view, layout, "a"), [], (x, z)) + map_elevation.room_floor(layout, "a")

    def by_both_ways(self, asked):
        for by_cell in (True, False):
            with self.subTest(by_cell=by_cell), mock.patch.object(elevation_read, "by_cell", return_value=by_cell):
                asked()

    def test_an_unfound_side_is_baked_as_a_closed_one_whichever_room_knows_the_secret(self):
        def asked():
            for second, gap, marked in itertools.product(("INDOORS", "FIELD"), self.GAPS, ("a", "b")):
                view, layout = self.secret("INDOORS", second, gap, marked)
                closed, shut = pair("INDOORS", second, gap, joined=False)
                for rid in ("a", "b"):
                    self.assertEqual(relief(view, layout, rid), relief(closed, shut, rid), (second, gap, marked, rid))
        self.by_both_ways(asked)

    def test_a_found_side_joins_both_floors_in_its_opening(self):
        def asked():
            for second, gap in itertools.product(("INDOORS", "FIELD"), self.GAPS):
                view, layout = self.secret("INDOORS", second, gap)
                for z in (-3.0, -1.5, 0.0, 1.5, 3.0):
                    self.assertAlmostEqual(self.found_height(view, layout, 8.0, z), height(view, layout, "b", -8.0, z), places=4)
                self.assertAlmostEqual(self.found_height(view, layout, 0.0, 0.0), 0.0, places=5)
        self.by_both_ways(asked)

    def test_the_found_ramp_is_the_ramp_of_an_open_way(self):
        for gap in self.GAPS:
            view, layout = self.secret("INDOORS", "INDOORS", gap)
            plain, open_layout = pair("INDOORS", "INDOORS", gap)
            for x, z in itertools.product((3.0, 5.0, 6.5, 7.0), (-4.0, -3.0, 0.0, 2.0)):
                self.assertAlmostEqual(self.found_height(view, layout, x, z), height(plain, open_layout, "a", x, z), places=5)

    def test_the_found_relief_is_the_unfound_one_with_its_ramps_behind(self):
        def asked():
            rooms = {"a": room("a", 0, 0, "INDOORS", {"east": "b", "north": "c"}), "b": room("b", 1, 0, "INDOORS", {"west": "a"}),
                     "c": room("c", 0, 1, "INDOORS", {"south": "a"})}
            rooms["a"]["exits"]["east"].update(flags=["EXIT", "DOOR"], door_flags=["HIDDEN"])
            view, layout = laid(rooms, {"b": 2.3, "c": 4.6})
            bare, found = relief(view, layout, "a"), terrain_facts.found_relief(view, layout, "a")
            self.assertEqual(found[:len(bare)], bare)
            self.assertEqual([int(found[k]) for k in range(len(bare), len(found), 6)], [2 + rh.STRAIGHT_CODE + rh.RAMP_CODE])
        self.by_both_ways(asked)

    def test_a_levelled_side_keeps_the_found_ramp_of_another_side(self):
        rooms = {"a": room("a", 0, 0, "INDOORS", {"east": "b", "north": "c"}), "b": room("b", 1, 0, "INDOORS", {"west": "a"}),
                 "c": room("c", 0, 1, "INDOORS", {"south": "a"})}
        rooms["a"]["exits"]["east"].update(flags=["EXIT", "DOOR"], door_flags=["HIDDEN"])
        view, layout = laid(rooms, {"b": 2.3, "c": 4.6})
        layout.props["wall_cover"] = {"a:north": [600, rh.WALL]}
        grounds = records(view, layout, {"a": relief(view, layout, "a")})
        baked, found = list(grounds.relief("a")), list(grounds.found_relief("a"))
        unlevelled = list(PackedFloat32Array(terrain_facts.found_relief(view, layout, "a")))
        self.assertNotEqual(baked, list(PackedFloat32Array(relief(view, layout, "a"))))
        self.assertEqual(found[:len(baked)], baked)
        self.assertEqual([int(found[k]) for k in range(len(baked), len(found), 6)], [2 + rh.STRAIGHT_CODE + rh.RAMP_CODE])
        for along in (-8.0, -4.0, 0.0, 4.0, 8.0):
            self.assertAlmostEqual(rh.side_lift(found, rh.LIFT_AT, 2, along), rh.side_lift(unlevelled, rh.LIFT_AT, 2, along), places=5)
        self.assertAlmostEqual(rh.drawn_height(found, [], (8.0, 0.0)), 2.3, places=5)

    def test_only_the_lower_room_of_a_secret_step_keeps_a_found_relief(self):
        view, layout = self.secret("INDOORS", "INDOORS", 2.3)
        self.assertEqual(terrain_facts.found_relief(view, layout, "b"), [])
        view, layout = pair("INDOORS", "INDOORS", 2.3)
        self.assertEqual(terrain_facts.found_relief(view, layout, "a"), [])


def shipped_grounds(folder):
    stored = game_file.read_file(os.path.join(folder, "layout.var"))
    table = stored["tables"]["grounds"]
    shared = stored["defaults"].get(table["defaults"], {})
    rows = {}
    for key, n in table["index"].items():
        raw = table["bytes"][table["starts"][n]:table["starts"][n + 1]]
        rows[str(key)] = dict(shared, **game_file.decode(zlib.decompress(raw[4:]) if table["packed"] else raw))
    return rows


def shipped_covers(folder, wanted):
    head = side_pieces_file.read_header(os.path.join(folder, "side_pieces.bin"))
    with gzip.open(os.path.join(folder, "edges.json.gz"), "rt", encoding="utf-8") as handle:
        doc = json.load(handle)
    of = collections.defaultdict(list)
    for edge in doc["edges"]:
        for rid in (edge.get("a"), edge.get("b")):
            if rid:
                of[rid].append(edge)
    faces = {}
    for frame in doc["frames"].values():
        if not wanted & frame["rooms"].keys():
            continue
        by = collections.defaultdict(list)
        for rid, row in frame["rooms"].items():
            by[int(row[4])].append(rid)
        for storey, rids in by.items():
            here = {rid: {"rect": list(frame_rect.lattice_rect(frame["rooms"][rid])), "floor": frame["rooms"][rid][5]} for rid in rids}
            own = [side_compose.void_way(e) for rid in sorted(here) for e in of.get(rid, ())]
            rest = side_frames.rests(here, {rid: here[rid]["rect"] for rid in rids}, own, 0, frozenset())
            faces.update(wall_cover.faces_of(here, own + rest, storey * grid.LEVEL_HEIGHT))
    return wall_cover.table(faces, head["edges"], head["side_index"], head["inside_only"])


def shipped_folder(case, *more):
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    folder = os.environ.get("MUME_WORLD_FINE") or os.path.join(root, "data", "world")
    names = ("layout.var", "side_pieces.bin", "edges.json.gz") + more
    if not all(os.path.exists(os.path.join(folder, name)) for name in names):
        case.skipTest("no %s in %s" % (", ".join(names), folder))
    return folder


def land_feet(folder):
    feet = []
    for rid, ends in way_records.game_ends(folder).items():
        for direction, record in ends.items():
            anchor = way_encode.decode(record, direction) if isinstance(record, dict) and record.get("way") else {}
            if way_heights.drawn(anchor) and way_heights.on_land(direction, anchor):
                feet.append((rid, direction, anchor))
    return feet


class ShippedFound(unittest.TestCase):
    @needs_bake
    def test_every_room_with_a_found_relief_keeps_its_baked_one_in_front(self):
        folder = shipped_folder(self)
        rooms = {rid: (list(row.get("rl") or []), list(row["hr"])) for rid, row in shipped_grounds(folder).items() if row.get("hr") is not None}
        covers = shipped_covers(folder, set(rooms))
        grounds = records(None, types.SimpleNamespace(props={"wall_cover": covers}), {rid: baked for rid, (baked, _) in rooms.items()})
        levelled, broken = [], []
        for rid, (shipped, found) in sorted(rooms.items()):
            with mock.patch.object(terrain_facts, "found_relief", return_value=found):
                baked, after = list(grounds.relief(rid) or []), list(grounds.found_relief(rid))
            if baked != shipped:
                levelled.append(rid)
            if after[:len(baked)] != baked or len(after) - len(baked) != len(found) - len(shipped):
                broken.append(rid)
        self.assertEqual(broken, [], "%d rooms with found rows, %d of them levelled (%s), broken %s" % (len(rooms), len(levelled), levelled, broken))

    @needs_bake
    def test_no_foot_on_land_stands_where_a_levelled_wall_moves_the_floor(self):
        folder = shipped_folder(self, "ways.json.gz")
        grounds, feet = shipped_grounds(folder), land_feet(folder)
        covers = shipped_covers(folder, {rid for rid, _, _ in feet})
        shapes = records(None, types.SimpleNamespace(props={"wall_cover": covers}), {rid: grounds[rid].get("rl") or [] for rid, _, _ in feet})
        levelled, moved = [], []
        for rid, direction, anchor in feet:
            row = grounds[rid]
            bare, after = list(row.get("rl") or []), list(shapes.relief(rid) or [])
            if after == bare or land_layout.surfaced_record(row):
                continue
            levelled.append(rid)
            scale, edge = min(float(row.get("s", 1.0)), 1.0), list(row.get("ed") or [])
            spots = [(point[0] * scale, point[2] * scale) for point in way_heights.samples(direction, anchor)]
            if any(abs(rh.drawn_height(bare, edge, at) - rh.drawn_height(after, edge, at)) > 0.005 for at in spots):
                moved.append("%s %s %s" % (rid, direction, anchor["way"]))
        self.assertEqual(moved, [], "%d feet on land, %d of them in levelled rooms (%s), moved %s" % (len(feet), len(levelled), levelled, moved))


if __name__ == "__main__":
    unittest.main()
