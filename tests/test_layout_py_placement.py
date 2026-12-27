import os
import random
import sys
import unittest
from unittest import mock

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake.layout_py import godot_math as gm
from bake.layout_py import layout_placement, map_layout, rect_index, rule_settings, rule_views, space_doors, space_schema, storey_rule, storeys
from bake.layout_py.godot_values import GodotObject, Rect2, Vector2, Vector2i, Vector3i


def layout_of(cells, levels=8):
    rooms = {rid: {"map_position_enu": list(cell), "exits": {}, "fields": {}} for rid, cell in cells.items()}
    return GodotObject("MapLayout", {"rooms": rooms, "settings": GodotObject("RuleSettings", {"storey_levels": levels})})


class GodotMathTest(unittest.TestCase):
    def test_int_maths_is_gdscripts(self):
        self.assertEqual(gm.idiv(-3, 2), -1)
        self.assertEqual(gm.idiv(3, -2), -1)
        self.assertEqual(gm.posmod(-3, 4), 1)
        self.assertEqual(gm.roundi(2.5), 3)
        self.assertEqual(gm.roundi(-2.5), -3)

    def test_sort_custom_orders_a_total_order_as_sorted(self):
        rng = random.Random(7)
        for size in (0, 1, 5, 16, 17, 40, 300):
            values = [rng.randrange(1000) * 1000 + i for i in range(size)]
            rng.shuffle(values)
            self.assertEqual(gm.sorted_by(values, lambda a, b: a < b), sorted(values))

    def test_sort_custom_keeps_every_item_under_a_broken_order(self):
        values = ["%d" % i for i in range(60)] + ["x%d" % i for i in range(20)]
        mixed = gm.sorted_by(values, lambda a, b: int(a) < int(b) if a.isdigit() and b.isdigit() else a < b)
        self.assertEqual(sorted(mixed), sorted(values))


class LegendHouseTest(unittest.TestCase):
    def place(self, terrain, x=-1.25, frame="town", patch=None):
        cells = {"arch": (0, 0, -1), "home": (0, 0, 0), "below": (-1, 2, -2)}
        rooms = layout_of(cells).rooms
        rooms["below"]["fields"]["terrain"] = [terrain]
        catalogue = GodotObject("MapCatalogue", {"rooms": rooms, "cells": {}, "server_ids": {}})
        layout = map_layout.new(catalogue)
        overlay = GodotObject("MapOverlay", {"data": {"rooms": {"below": patch or {}}, "areas": {}, "regions": {}, "terrain": {}}, "found": {}})
        sky = rule_views.Reads(catalogue, overlay, layout).sky
        layout.props["settings"] = rule_settings.new()
        layout.places.local.update({rid: Vector3i(*cell) for rid, cell in cells.items()})
        layout.frames.frame_of.update({"arch": "town", "below": frame, "home": "study"})
        layout.rects.centres["below"] = Vector2(x, 2.25)
        layout.rects.sizes["below"] = Vector2(0.5, 5.5)
        rect_index.enter(layout.frames.cells.setdefault(frame, {}), "below", map_layout.cells_under(layout, "below"))
        front = {"room": "arch", "dir": "west", "to": "home"}
        layout.doors.front_ways["study"] = front
        record = {"id": "study", "icon": "house", "parent": "town", "front": front, "front_level": 0,
                  "box": {"low": gm.ZERO3I, "high": gm.ZERO3I},
                  "entry": {"display": "instance", "portals": {"front": {"look": "door"}}}}
        layout_placement.place(layout, record, sky)
        layout_placement.legend_placed(record)
        self.assertEqual(space_doors.front_look(record), "door")
        self.assertEqual(map_layout.front_way(layout, "study")["to"], "home")
        self.assertEqual(bool(layout.claimed.cells.get("town")), space_schema.legend_house(record))
        return record

    def test_a_house_over_an_open_path_leaves_the_door_only(self):
        record = self.place("ROAD")
        self.assertFalse(space_schema.legend_house(record))
        self.assertEqual(record["front_fit"]["size"], gm.ZERO2)

    def test_a_roofed_city_room_holds_a_house_but_an_open_square_does_not(self):
        self.assertTrue(space_schema.legend_house(self.place("CITY", patch={"sky": "roofed"})))
        self.assertFalse(space_schema.legend_house(self.place("CITY", patch={"sky": "open"})))

    def test_a_basement_a_touching_edge_or_a_different_frame_leaves_the_house(self):
        self.assertTrue(space_schema.legend_house(self.place("TUNNEL")))
        self.assertTrue(space_schema.legend_house(self.place("ROAD", x=-1.75)))
        self.assertTrue(space_schema.legend_house(self.place("ROAD", frame="other")))


class RectIndexTest(unittest.TestCase):
    def test_a_rect_covers_the_cells_its_middle_points_fall_in(self):
        self.assertEqual(rect_index.rect_cells(Rect2(-0.5, -0.5, 2.0, 1.0), 3), [Vector3i(0, 0, 3), Vector3i(1, 0, 3)])
        self.assertEqual(rect_index.rect_cells(Rect2(0.1, 0.1, 0.2, 0.2), 0), [Vector3i(0, 0, 0)])

    def test_a_centre_on_a_cell_edge_belongs_to_the_lower_cell(self):
        self.assertEqual(rect_index.centre_cell(Vector2(0.5, -0.5), 1), Vector3i(0, -1, 1))

    def test_rooms_enter_and_leave_an_index_without_touching_shared_lists(self):
        shared = ["a"]
        cells = {Vector3i(0, 0, 0): shared}
        rect_index.enter(cells, "b", [Vector3i(0, 0, 0)])
        self.assertEqual(shared, ["a"])
        self.assertEqual(cells[Vector3i(0, 0, 0)], ["a", "b"])
        rect_index.leave(cells, "a", [Vector3i(0, 0, 0)])
        rect_index.leave(cells, "b", [Vector3i(0, 0, 0)])
        self.assertNotIn(Vector3i(0, 0, 0), cells)


class StoreysTest(unittest.TestCase):
    def test_a_storey_that_does_not_fit_takes_the_nearest_free_level(self):
        layout = layout_of({"1": (0, 0, 0), "2": (1, 0, 0)})
        taken = {Vector3i(0, 0, 0): "9", Vector3i(1, 0, 1): "8"}
        self.assertEqual(storeys.free_offset(layout, ["1", "2"], taken), Vector3i(0, 0, -1))

    def test_ways_out_of_a_storey_bound_its_level(self):
        layout = layout_of({"1": (0, 0, 0), "2": (5, 5, 0)})
        cells = {"2": Vector3i(5, 5, 4)}
        self.assertEqual(storeys.storey_bounds(layout, ["1"], cells, [["1", "2", 1]]), Vector2i(-storeys.UNBOUNDED, 3))


class StoreyRuleTest(unittest.TestCase):
    def layout(self, rooms, z, exits=None):
        exits = exits or {}
        catalogue = {rid: {"name": name, "fields": {"terrain": [terrain]}, "exits": exits.get(rid, {}), "map_position_enu": [i, 0, z[rid]]}
                     for i, (rid, (name, terrain)) in enumerate(rooms.items())}
        empty = lambda cls, *names: GodotObject(cls, {name: {} for name in names})
        return GodotObject("MapLayout", {"rooms": catalogue, "frames": empty("LayoutFrames", "frame_of", "spaces", "groups"),
                                         "rects": empty("RoomRects", "sizes", "centres", "realised", "scales", "authored"),
                                         "places": empty("RoomPlaces", "local")})

    def test_a_room_off_the_ground_without_a_reason_stands_on_storey_0(self):
        decided = storey_rule.decide(self.layout({"1": ("A field", "FIELD")}, {"1": 2}), storey_rule.Given())
        self.assertEqual([entry["room"] for entry in decided["dropped"]], ["1"])

    def test_words_of_a_treetop_keep_a_room_one_climbs_to(self):
        rooms = {"1": ("Foot of an oak", "FOREST"), "2": ("On a flet", "FOREST")}
        exits = {"1": {"up": {"flags": ["EXIT"], "outgoing": ["2"]}}, "2": {"down": {"flags": ["EXIT"], "outgoing": ["1"]}}}
        decided = storey_rule.decide(self.layout(rooms, {"1": 0, "2": 1}, exits), storey_rule.Given())
        self.assertEqual(decided["storeys"]["2"]["reason"], "words:flet:name")
        self.assertEqual(decided["dropped"], [])


class StandingPlaceBehindAHouseTest(unittest.TestCase):
    AT = Vector2(0.0, 4.5)
    SIZE = Vector2(10.4, 8.83)

    def cleared(self, x, y, frame="", claimed=()):
        rooms = {rid: {"map_position_enu": [0, 0, 0], "exits": {}, "fields": {}} for rid in ("1", "2")}
        layout = map_layout.new(GodotObject("MapCatalogue", {"rooms": rooms, "cells": {}, "server_ids": {}}))
        layout.rects.centres["2"] = Vector2(x, y)
        layout.frames.frame_of["2"] = frame
        layout.rects.realised["2"] = frame
        return layout_placement.clear_behind(layout, "1", set(claimed), Vector2(0.0, 1.0), Vector2(0.0, 0.0), self.AT, self.SIZE)

    def test_the_back_wall_ends_short_of_the_next_rooms_middle_and_the_front_stays(self):
        at, size = self.cleared(0.0, 0.5)
        self.assertAlmostEqual(at.y + size.y * 0.5, 8.0 - layout_placement.STANDING_CLEAR, places=4)
        self.assertAlmostEqual(at.y - size.y * 0.5, self.AT.y - self.SIZE.y * 0.5, places=4)
        self.assertAlmostEqual(at.x, self.AT.x, places=4)
        self.assertAlmostEqual(size.x, self.SIZE.x, places=4)

    def test_a_house_with_no_other_room_under_it_keeps_its_size(self):
        for name, said in (("past the back wall", (0.0, 1.0)), ("beside it", (0.5, 0.5)), ("in another frame", (0.0, 0.5, "space:s")),
                           ("its own room", (0.0, 0.5, "", ("2",)))):
            with self.subTest(name):
                self.assertEqual(self.cleared(*said), (self.AT, self.SIZE))


class SpaceDoorsTest(unittest.TestCase):
    def test_a_hand_front_is_read_along_the_side_and_snapped(self):
        self.assertEqual(space_doors.hand_front("north", Vector2(3.333, 8.0), Vector2(4.0, 2.0)), {"along": 3.33, "width": 4.0, "depth": 2.0})
        self.assertEqual(space_doors.hand_front("up", Vector2(1.0, 1.0), None), {})
        self.assertEqual(space_doors.hand_front("south", Vector2(8.0, -16.0), Vector2(32.0, 16.0)), {"along": 8.0, "width": 32.0, "depth": 16.0})

    def test_a_hand_portal_on_an_exit_without_a_target_stands_and_invents_none(self):
        layout = layout_of({"1": (0, 0, 0), "2": (5, 0, 0)})
        layout.rooms["1"]["exits"] = {"east": {"flags": ["EXIT"], "outgoing": []}, "west": {"flags": ["EXIT"], "outgoing": ["2"]},
                                    "south": {"flags": [], "outgoing": []}}
        record = {"hand_ways": [{"room": "1", "side": side, "display": "portal"} for side in ("east", "west", "north", "south")]}
        with mock.patch.object(space_doors.ml, "resolve_key", lambda _layout, key: key):
            self.assertEqual(space_doors.unmapped_ways(layout, record), [["1", "east", ""]])

    def test_an_unmapped_way_said_drawn_gets_its_door_and_portal_and_one_said_bare_gets_none(self):
        rooms = {rid: {"map_position_enu": [x, 0, 0], "exits": {}, "fields": {}} for rid, x in (("1", 0), ("2", 10), ("3", 20), ("4", 30))}
        for rid in ("1", "4"):
            rooms[rid]["exits"]["east"] = {"flags": ["EXIT"], "outgoing": []}
        layout = map_layout.new(GodotObject("MapCatalogue", {"rooms": rooms, "cells": {}, "server_ids": {}}))
        front = {"room": "2", "dir": "down", "to": "3"}
        entry = {"front": "2 down", "portals": {"1 east": {"look": "model"}, "4 east": {"look": "none"}}}
        layout.frames.spaces["space:s"] = {"display": "portal", "front": front, "parent": "", "claimed": ["3"], "members": ["3"], "icon": "path",
                                           "entry": entry, "hand_ways": space_schema.said_ways(entry)}
        layout.doors.front_ways["space:s"] = front
        with mock.patch.object(space_doors.ml, "resolve_key", lambda _layout, key: key):
            space_doors.place_side_doors(layout)
        self.assertEqual(list(layout.doors.side_doors), ["1"])
        self.assertEqual([(p["key"], p["look"], p["to"], p["by"]) for p in layout.doors.portals["space:s"]], [("1 east", "model", "", "hand")])

    def test_a_size_alone_on_a_front_portal_is_its_width_and_depth_and_moves_nothing(self):
        entry = {"front": "out east", "portals": {"out east": {"size": [0.5, 0.25]}}}
        stated = layout_placement.hand_footprint(space_schema.said_fit(entry), {})
        self.assertEqual(space_doors.hand_front("east", None, stated["size"]), {"width": 4.0, "depth": 8.0})

    def test_how_far_a_front_stands_over_its_line_reaches_the_hand_front(self):
        entry = {"front": "out east", "portals": {"out east": {"size": [0.5, 0.25], "over_line": 4}}}
        stated = layout_placement.hand_footprint(space_schema.said_fit(entry), {})
        self.assertEqual(space_doors.hand_front("east", None, stated["size"], space_schema.said_fit(entry)["over_line"]),
                         {"width": 4.0, "depth": 8.0, "over_line": 4.0})


if __name__ == "__main__":
    unittest.main()
