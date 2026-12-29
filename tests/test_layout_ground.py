import os
import sys
import unittest
from types import MappingProxyType
from unittest import mock

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake.layout import land_layout
from bake.layout_py import face_depth, ground_choice, ground_records, map_elevation, map_layout, rule_views, space_elevation, terrain_facts, world_surface
from bake.layout_py.godot_values import NULL_CALLABLE, Bound, GodotObject, Vector3i
from bake.layout_rooms import front_stairs
from bake.shared import relief_height
from bake.ways import way_encode, way_heights

FRAME = "space:t"


class Cells:
    def height_at(self, x, y):
        return 10.0 * x + y


def room(rid, x, y, terrain, exits=None, storey=0):
    rows = {}
    for direction, target in (exits or {}).items():
        rows[direction] = {"outgoing": [target], "flags": ["EXIT"], "door_name": ""}
    return {"room_id": rid, "server_id": "", "name": "Room " + rid, "fields": {"terrain": [terrain], "description": ["A plain place."]},
            "exits": rows, "map_position_enu": [x, y, storey]}


def made(rooms, frame=FRAME, elevation=None, bake_folder=""):
    cells = {}
    for rid, entry in rooms.items():
        p = entry["map_position_enu"]
        cells.setdefault(Vector3i(p[0], p[1], p[2]), []).append(rid)
    obj = GodotObject
    layout = obj("MapLayout", {
        "rooms": rooms, "cells": cells, "_world_cells": {} if frame else cells, "paths_drawn": False, "wall_cover": {},
        "version": 0, "surface_version": 0, "elevation_version": 0,
        "frames": obj("LayoutFrames", {"spaces": {}, "frame_of": dict.fromkeys(rooms, frame) if frame else {},
                                       "cells": {frame: cells} if frame else {}, "chain": {}, "groups": {}, "group_of": {},
                                       "fronts_from": {}, "order": []}),
        "rects": obj("RoomRects", {"sizes": {}, "centres": {}, "scales": {}, "realised": {}, "authored": {}}),
        "places": obj("RoomPlaces", {"local": {}, "hand": {}, "version": 0}),
        "lifted": obj("RoomLifts", {"lifts": {}, "subs": {}}),
        "claimed": obj("SpaceClaims", {"cells": {}}),
        "doors": obj("SpaceDoors", {"front_ways": {}}),
        "land": obj("LandState", {"elevation": dict(elevation or {}), "elevation_records": {}, "border_ways": {}, "ledge_rooms": {},
                                  "under": {}, "under_paths": {}, "bridges": {}, "decks": {}, "sampler": NULL_CALLABLE}),
        "ground": obj("GroundChoice", {"land": obj("GroundLand", {"source": 0, "surface": None})}),
        "version": 0, "surface_version": 0, "elevation_version": 0,
    })
    catalogue = obj("MapCatalogue", {"rooms": rooms, "cells": {}, "layout": layout, "bake_folder": bake_folder})
    overlay = obj("MapOverlay", {"data": {"rooms": {}, "areas": {}, "regions": {}, "terrain": {}}, "found": {}})
    return catalogue, overlay, layout


def square(centre, around, exits=None):
    rooms = {"c": room("c", 0, 0, centre, exits)}
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            if dx or dy:
                rid = "n%d%d" % (dx + 1, dy + 1)
                rooms[rid] = room(rid, dx, dy, around)
    return rooms


def view_of(catalogue, overlay, layout):
    return space_elevation.Solver(catalogue, overlay, layout).reads.catalogue


class Relief(unittest.TestCase):
    def test_hills_all_round_rise_to_the_hill_height(self):
        catalogue, overlay, layout = made(square("HILLS", "HILLS"))
        relief = terrain_facts.relief_of(view_of(catalogue, overlay, layout), layout, "c")
        self.assertEqual(relief[2:11], [relief_height.r(3.4)] * 9)
        self.assertEqual(len(relief), 12)

    def test_a_way_up_beside_flattens_the_shared_rise(self):
        rooms = square("HILLS", "HILLS")
        rooms["n21"]["exits"]["up"] = {"outgoing": ["c"], "flags": ["EXIT"], "door_name": ""}
        catalogue, overlay, layout = made(rooms)
        relief = terrain_facts.relief_of(view_of(catalogue, overlay, layout), layout, "c")
        self.assertEqual(relief[2], relief_height.r(3.4))
        self.assertEqual(relief[6], relief_height.r(3.4))
        self.assertEqual(relief[9], 0.0)

    def test_no_hills_asked_no_relief(self):
        catalogue, overlay, layout = made(square("HILLS", "HILLS"))
        self.assertEqual(terrain_facts.relief_of(view_of(catalogue, overlay, layout), layout, "c", False), [])

    def test_a_world_grid_floor_has_no_relief_row(self):
        catalogue, overlay, layout = made(square("HILLS", "HILLS"), frame="")
        self.assertTrue(terrain_facts.grid_floor(layout, "c"))
        self.assertEqual(terrain_facts.relief_of(view_of(catalogue, overlay, layout), layout, "c"), [])


class Controls(unittest.TestCase):
    def test_no_elevation_no_controls(self):
        catalogue, overlay, layout = made(square("FIELD", "FIELD"))
        self.assertEqual(map_elevation.controls(view_of(catalogue, overlay, layout), layout, "c"), [])

    def test_a_joined_neighbour_meets_halfway(self):
        rooms = {"a": room("a", 0, 0, "FIELD", {"east": "b"}), "b": room("b", 1, 0, "FIELD", {"west": "a"})}
        catalogue, overlay, layout = made(rooms, elevation={"a": 2.0})
        lift = map_elevation.controls(view_of(catalogue, overlay, layout), layout, "a")
        self.assertEqual(lift[3], -1.0)
        self.assertEqual(lift[1], 0.0)

    def test_an_unjoined_cliff_is_no_slope(self):
        rooms = {"a": room("a", 0, 0, "FIELD"), "b": room("b", 1, 0, "FIELD")}
        catalogue, overlay, layout = made(rooms, elevation={"a": 2.0})
        view = view_of(catalogue, overlay, layout)
        self.assertFalse(map_elevation.continuous(view, layout, "a", 2, "b"))
        self.assertEqual(map_elevation.controls(view, layout, "a")[3], 0.0)


class Across(unittest.TestCase):
    def test_a_raised_neighbour_shows_a_face(self):
        rooms = {"a": room("a", 0, 0, "FIELD"), "b": room("b", 1, 0, "FIELD")}
        catalogue, overlay, layout = made(rooms, elevation={"b": 3.0})
        step = map_elevation.across(view_of(catalogue, overlay, layout), layout, "a", 2)
        self.assertEqual((step["room"], step["rise"], step["joined"], step["face"]), ("b", 3.0, False, True))

    def two_across(self, a_exits=None, c_exits=None):
        rooms = {"a": room("a", 0, 0, "FIELD", a_exits), "b": room("b", 1, 0, "FIELD"), "c": room("c", 1, 0, "FIELD", c_exits)}
        catalogue, overlay, layout = made(rooms, elevation={"b": 3.0})
        step = map_elevation.across(view_of(catalogue, overlay, layout), layout, "a", 2)
        return step["room"], step["rise"], step["joined"], step["face"]

    def test_the_exit_picks_the_room_across(self):
        self.assertEqual(self.two_across(a_exits={"east": "c"}), ("c", 0.0, True, False))

    def test_a_one_way_coming_in_picks_the_room_across(self):
        self.assertEqual(self.two_across(c_exits={"west": "a"}), ("c", 0.0, True, False))

    def test_with_no_way_the_first_room_across_stands(self):
        self.assertEqual(self.two_across(), ("b", 3.0, False, True))

    def test_nothing_beside_nothing_across(self):
        catalogue, overlay, layout = made({"a": room("a", 0, 0, "FIELD")})
        self.assertEqual(map_elevation.across(view_of(catalogue, overlay, layout), layout, "a", 0), {})


class GroundAt(unittest.TestCase):
    def test_the_ground_is_the_relief_height_at_the_point(self):
        catalogue, overlay, layout = made(square("MOUNTAINS", "HILLS"))
        solver = space_elevation.Solver(catalogue, overlay, layout)
        relief = terrain_facts.relief_of(solver.reads.catalogue, layout, "c")
        self.assertEqual(solver.ground_at("c", (6.0, 7.0)), relief_height.relief_height(relief, (6.0, -7.0)))
        self.assertEqual(solver.ground_at("nowhere", (6.0, 7.0)), 0.0)


class Shells(unittest.TestCase):
    def test_the_shell_owns_the_rooms_its_record_names_and_none_without_one(self):
        catalogue, overlay, layout = made({"a": room("a", 0, 0, "CAVERN"), "b": room("b", 1, 0, "CAVERN")})
        view = view_of(catalogue, overlay, layout)
        self.assertFalse(map_elevation.shell_owns(view, "a"))
        catalogue.meta["cave_shells"] = {"a": True}
        self.assertEqual([map_elevation.shell_owns(view, rid) for rid in ("a", "b")], [True, False])


if __name__ == "__main__":
    unittest.main()


def reads_of(catalogue, overlay, layout):
    return rule_views.Reads(catalogue, overlay, layout)


def way_down(way="hole"):
    return way_encode.decode(way_encode.encode("down", {"at": [0.0, 0.0], "facing": 0.0, "way": way, "placed_by": "default"}), "down")


class GroundShape(unittest.TestCase):
    def test_an_outdoor_grid_room_is_flat_over_its_floor_grid(self):
        catalogue, overlay, layout = made(square("FIELD", "FIELD"), frame="")
        relief, edge = ground_records.ground_shape(reads_of(catalogue, overlay, layout), layout, "c")
        self.assertEqual(relief[2:11], [0.0] * 9)
        self.assertEqual(len(relief), 12)
        self.assertEqual(len(edge), relief_height.GRID_SIZE)
        self.assertEqual(edge[3:], [0.0] * relief_height.GRID_COUNT ** 2)

    def test_a_raised_grid_room_keeps_its_land_below_its_floor(self):
        catalogue, overlay, layout = made(square("FIELD", "FIELD"), frame="", elevation={"c": 1.5})
        edge = terrain_facts.land_edge(view_of(catalogue, overlay, layout), layout, "c")
        self.assertEqual(edge[2], 1.5)
        self.assertEqual(set(edge[3:]), {-1.5})

    def test_an_indoor_room_has_no_ground_shape(self):
        catalogue, overlay, layout = made(square("INDOORS", "INDOORS"), frame="")
        self.assertEqual(ground_records.ground_shape(reads_of(catalogue, overlay, layout), layout, "c"), ([], []))

    def test_a_room_off_the_grid_eases_no_edge_without_land(self):
        catalogue, overlay, layout = made(square("FIELD", "FIELD"))
        self.assertEqual(terrain_facts.land_edge(view_of(catalogue, overlay, layout), layout, "c"), [])

    def test_a_sampled_land_is_read_at_the_cell_corners_and_between_them(self):
        catalogue, overlay, layout = made(square("FIELD", "FIELD"), frame="")
        layout.ground.props["land"] = world_surface.GroundLand.of_sampler(Bound(Cells(), "height_at", "RefCounted(cells)::height_at"))
        self.assertEqual(ground_choice.lattice(layout, (0.0, 0.0), 16.0, 2), [0.0, 10.0, -1.0, 9.0])
        self.assertEqual(ground_choice.land_at_point(layout, 8.0, -8.0), 5.5)
        self.assertEqual(ground_choice.at_cell(layout, (1, 1, 0)), 11.0)


class GroundRecords(unittest.TestCase):
    def test_a_record_answers_the_ground_choice(self):
        catalogue, overlay, layout = made(square("FIELD", "FIELD"), frame="", elevation={"c": 1.5})
        record = ground_records.Records(reads_of(catalogue, overlay, layout), layout)["c"]
        self.assertEqual((record.get("f"), record.get("g", "same"), record.get("s", 1.0), record.get("S", False)), (1.5, 0.0, 1.0, False))
        self.assertTrue(record.get("q"))
        self.assertEqual(record.get("rl"), ground_records.ground_shape(reads_of(catalogue, overlay, layout), layout, "c")[0])

    def test_a_record_of_the_room_rules_asked_with_no_world_is_refused(self):
        catalogue, overlay, layout = made(square("FIELD", "FIELD"), frame="")
        record = ground_records.Records(reads_of(catalogue, overlay, layout), layout)["c"]
        with self.assertRaises(ground_records.Unasked):
            record.get("gc")

    def test_a_way_down_on_an_outdoor_grid_room_stands_on_the_land(self):
        for terrain, by in (("FIELD", way_heights.BY_LAND), ("INDOORS", way_heights.BY_PLANE)):
            catalogue, overlay, layout = made(square(terrain, terrain), frame="")
            positions = {rid: tuple(entry["map_position_enu"]) for rid, entry in layout.rooms.items()}
            laid = front_stairs.laid_of(reads_of(catalogue, overlay, layout), layout, land_layout.SampledLand(""), positions)
            self.assertEqual(way_heights.foot(laid, "c", "down", way_down(), "")["by"], by, terrain)


class WayRecords(unittest.TestCase):
    """The ground records of the ways steps: the land heights round a room (`ed`) stand only where its drawn floor asks for them."""

    CASES = MappingProxyType({"on the grid": (("FIELD", "FIELD"), ""), "indoors": (("INDOORS", "INDOORS"), ""), "hills off the grid": (("HILLS", "HILLS"), FRAME),
             "flat off the grid": (("FIELD", "FIELD"), FRAME)})

    def grounds(self, terrains, frame):
        """The records of a made-up layout, asked only for the keys its few parts can answer."""
        catalogue, overlay, layout = made(square(*terrains), frame=frame)
        grounds = ground_records.Grounds(reads_of(catalogue, overlay, layout), layout)
        for asks in (grounds.asks, grounds.surfaced_asks):
            asks.update(dict.fromkeys(set(ground_records.WAY_KEYS) - {"f", "g", "rl", "ed", "s", "q"}, lambda _rid: None))
        return grounds

    def test_a_surfaced_rooms_relief_is_the_one_its_edge_would_give(self):
        for eased in ([], [1.0]):
            for name, given in self.CASES.items():
                with self.subTest(name=name, eased=eased), mock.patch.object(terrain_facts, "eased_edge", return_value=eased):
                    grounds = self.grounds(*given)
                    self.assertEqual(ground_records.bare_relief(grounds.reads, grounds.layout, "c"),
                                     ground_records.ground_shape(grounds.reads, grounds.layout, "c")[0])

    def test_a_surfaced_room_keeps_every_way_key_but_the_edge_and_reads_no_land_for_it(self):
        with mock.patch.object(ground_records.Grounds, "surfaced", return_value=True):
            whole = self.grounds(*self.CASES["on the grid"])
            asked = {key: found for key in ground_records.WAY_KEYS if (found := whole.value("c", key)) is not None}
            self.assertIn("ed", asked)
            with mock.patch.object(terrain_facts, "floor_grid", side_effect=AssertionError("the land round the room")):
                record = self.grounds(*self.CASES["on the grid"]).way_record("c")
        del asked["ed"]
        self.assertIn("rl", asked)
        self.assertEqual((record, list(record)), (asked, list(asked)))

    def test_a_room_that_is_not_surfaced_keeps_its_edge(self):
        with mock.patch.object(ground_records.Grounds, "surfaced", return_value=None):
            grounds = self.grounds(*self.CASES["on the grid"])
            self.assertEqual(len(grounds.way_record("c")["ed"]), relief_height.GRID_SIZE)


class FaceDepth(unittest.TestCase):
    def test_a_raised_neighbour_stands_its_cliff_into_the_room(self):
        rooms = {"a": room("a", 0, 0, "FIELD"), "b": room("b", 1, 0, "FIELD")}
        catalogue, overlay, layout = made(rooms, elevation={"b": 3.0})
        view = view_of(catalogue, overlay, layout)
        self.assertAlmostEqual(face_depth.face_depth(view, layout, "a", 2), 4.3)
        self.assertAlmostEqual(face_depth.face_depth(view, layout, "b", 0), 0.6 + 0.25 * 3.0 + 0.3)

    def test_a_low_step_or_nothing_beside_has_no_face(self):
        rooms = {"a": room("a", 0, 0, "FIELD"), "b": room("b", 1, 0, "FIELD")}
        catalogue, overlay, layout = made(rooms, elevation={"b": 2.0})
        view = view_of(catalogue, overlay, layout)
        self.assertEqual([face_depth.face_depth(view, layout, "a", side) for side in range(4)], [0.0] * 4)
