import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake.layout_py import godot_math as gm
from bake.layout_py import ground_choice, layout_land, layout_seat, map_elevation, map_presentation, relief_scale, space_elevation
from bake.layout_py.godot_values import GodotObject, Vector3i


def room(rid, x, terrain, name, exits, description="A plain room."):
    rows = {}
    for direction, target in exits.items():
        rows[direction] = {"outgoing": [target], "flags": ["EXIT"], "door_name": ""}
    return {"room_id": rid, "server_id": "", "name": name, "fields": {"terrain": [terrain], "description": [description]},
            "exits": rows, "map_position_enu": [x, 0, 0]}


def made(rooms, overlay_rooms=None, bridges=(), frame=""):
    cells = {}
    for rid, entry in rooms.items():
        p = entry["map_position_enu"]
        cells.setdefault(Vector3i(p[0], p[1], p[2]), []).append(rid)
    obj = GodotObject
    layout = obj("MapLayout", {
        "rooms": rooms, "cells": cells, "_world_cells": cells,
        "frames": obj("LayoutFrames", {"spaces": {}, "frame_of": dict.fromkeys(rooms, frame) if frame else {}, "cells": {}, "chain": {}, "groups": {}, "group_of": {},
                                       "fronts_from": {}, "order": []}),
        "rects": obj("RoomRects", {"sizes": {}, "centres": {}, "scales": {}, "realised": {}, "authored": {}}),
        "places": obj("RoomPlaces", {"local": {}, "version": 0}),
        "lifted": obj("RoomLifts", {"lifts": {}, "subs": {}}),
        "land": obj("LandState", {"elevation": {}, "elevation_records": {}, "border_ways": {}, "ledge_rooms": {}, "hand_stands": {}, "under": {},
                                  "bridges": dict.fromkeys(bridges, True), "bank_words": None, "way_words": None}),
        "ground": obj("GroundChoice", {"land": obj("GroundLand", {"source": 0})}),
        "elevation_groups": [], "elevation_counts": {}, "elevation_version": 0, "version": 0, "surface_version": 0, "apply_ms": {},
    })
    catalogue = obj("MapCatalogue", {"rooms": rooms, "cells": {}, "layout": layout})
    data = {"rooms": overlay_rooms or {}, "areas": {}, "regions": {}, "terrain": {}}
    overlay = obj("MapOverlay", {"data": data, "found": {}})
    return catalogue, overlay, layout


class Solve(unittest.TestCase):
    def test_a_ramp_under_rock_rises_half_a_storey(self):
        rooms = {"1": room("1", 0, "TUNNEL", "A Low Tunnel", {"up": "2"}), "2": room("2", 1, "TUNNEL", "A High Tunnel", {"down": "1"})}
        catalogue, overlay, layout = made(rooms, frame="space:t")
        solved = space_elevation.solve(catalogue, overlay, layout)
        self.assertEqual([group["kind"] for group in solved["groups"]], ["ramp"])
        self.assertEqual(solved["heights"], {"2": gm.snappedf(space_elevation.RAMP, 0.01)})
        self.assertEqual(solved["records"]["2"]["origin"], "rule")
        self.assertEqual(solved["ways"]["1:up"]["rise"], gm.snappedf(space_elevation.RAMP, 0.01))
        self.assertEqual(solved["ways"]["2:down"]["rise"], -gm.snappedf(space_elevation.RAMP, 0.01))

    def test_an_indoor_storey_is_left_for_a_space(self):
        rooms = {"1": room("1", 0, "INDOORS", "A Hall", {"up": "2"}), "2": room("2", 1, "INDOORS", "An Attic", {"down": "1"})}
        catalogue, overlay, layout = made(rooms, frame="space:t")
        solved = space_elevation.solve(catalogue, overlay, layout)
        self.assertEqual([group["kind"] for group in solved["groups"]], ["storey"])
        self.assertFalse(solved["groups"][0]["raised"])
        self.assertEqual(solved["heights"], {})

    def test_written_into_the_layout(self):
        rooms = {"1": room("1", 0, "TUNNEL", "A Low Tunnel", {"up": "2"}), "2": room("2", 1, "TUNNEL", "A High Tunnel", {"down": "1"})}
        catalogue, overlay, layout = made(rooms, frame="space:t")
        solved = space_elevation.solve(catalogue, overlay, layout)
        layout_land.apply_elevation(layout, solved)
        self.assertEqual(layout.land.elevation, {"2": gm.snappedf(space_elevation.RAMP, 0.01)})
        self.assertIs(layout.elevation_groups[0], solved["groups"][0])
        self.assertEqual(layout.elevation_version, 1)

    def test_what_a_hand_line_stood_is_kept_for_its_receipt(self):
        rooms = {"1": room("1", 0, "TUNNEL", "A Low Tunnel", {"up": "2"}), "2": room("2", 1, "TUNNEL", "A High Tunnel", {"down": "1"})}
        catalogue, overlay, layout = made(rooms, frame="space:t", overlay_rooms={"1": {"climb": {"rise": 3.0}}, "2": {"elevation": 1.0}})
        layout_land.apply_elevation(layout, space_elevation.solve(catalogue, overlay, layout))
        self.assertEqual(sorted(layout.land.hand_stands["1"]), ["climb"])
        self.assertEqual(layout.land.hand_stands["2"], {"elevation": 1.0})


class NoRiseOnTheWorldsGround(unittest.TestCase):
    """The edges step takes a world room of storey 0 that is not realised as never raised (Layout.never_raised) and asks the land
    for no face there. So no rule of the layout may raise one: not its words, its hand entries, its ridge nor its joined decks."""

    def laid_out(self, frame):
        rooms = {"1": room("1", 0, "TUNNEL", "A Low Tunnel", {"up": "2", "west": "6"}), "2": room("2", 1, "TUNNEL", "A High Tunnel", {"down": "1", "east": "3"}),
                 "3": room("3", 2, "TUNNEL", "A High Tunnel", {"west": "2", "east": "4"}), "4": room("4", 3, "TUNNEL", "A Bridge", {"west": "3"}),
                 "5": room("5", 4, "TUNNEL", "A Shelf", {}), "6": room("6", -1, "TUNNEL", "A Tunnel's End", {"east": "1"})}
        catalogue, overlay, layout = made(rooms, {"1": {"climb": {"rise": 3.0}}, "5": {"elevation": 2.0}}, bridges=("3", "4"), frame=frame)
        layout_land.apply_elevation(layout, space_elevation.solve(catalogue, overlay, layout))
        layout_seat.realise(layout)
        view = space_elevation.Solver(catalogue, overlay, layout).reads.catalogue
        return ({rid for rid in rooms if ground_choice.raise_of(layout, rid) != 0.0},
                {rid for rid in rooms if any(map_presentation.raised_face(view, layout, rid, side) for side in range(4))})

    def test_what_raises_the_rooms_of_a_space_raises_none_on_the_worlds_ground(self):
        raised, faced = self.laid_out("space:t")
        self.assertEqual(raised, {"2", "3", "4", "5"}, "words, ridge, decks and hand do not all raise their room in a space: the map tests nothing")
        self.assertTrue(faced)
        self.assertEqual(self.laid_out(""), (set(), set()))


class StepOntoALiftedHouse(unittest.TestCase):
    """117725 east (FIX.1978): the street stands 2.7 over the world's level, the house beyond 0.3 over its own drawn ground at 5.3."""

    def test_the_step_is_the_difference_of_the_floors(self):
        rooms = {"1": room("1", 0, "CITY", "A Street", {}), "2": room("2", 1, "INDOORS", "A House", {})}
        catalogue, overlay, layout = made(rooms, frame="space:t")
        layout.land.elevation["1"] = 2.7
        layout.rects.realised["2"] = "space:t"
        layout.lifted.lifts["2"] = 0.3
        layout.frames.spaces["space:t"] = {"drawn": {"ground": 5.3}}
        layout.frames.cells["space:t"] = layout.cells
        layout.props["paths_drawn"] = False
        layout.props["doors"] = GodotObject("MapDoors", {"front_ways": {}})
        layout.ground.land.props["surface"] = None
        view = space_elevation.Solver(catalogue, overlay, layout).reads.catalogue
        east = map_elevation.across(view, layout, "1", 2)
        west = map_elevation.across(view, layout, "2", 0)
        self.assertAlmostEqual(east["ground"], 2.9)
        self.assertAlmostEqual(east["rise"], 2.9)
        self.assertAlmostEqual(west["rise"], -2.9)


class Linear(unittest.TestCase):
    def test_solves_a_chain_of_rises(self):
        normal = [[0.0] * 3 for _ in range(3)]
        right = [0.0] * 3
        space_elevation.add_equation(normal, right, 1, 0, 2.0, 1.0)
        space_elevation.add_equation(normal, right, 2, 1, 3.0, 1.0)
        normal[0][0] += 0.0001
        x = space_elevation.solve_linear(normal, right)
        self.assertAlmostEqual(x[1] - x[0], 2.0)
        self.assertAlmostEqual(x[2] - x[1], 3.0)


class Relief(unittest.TestCase):
    def test_asked_is_clamped_and_only_numbers_count(self):
        self.assertEqual(relief_scale.asked({"relief_scale": 0.2}), relief_scale.LOWEST)
        self.assertEqual(relief_scale.asked({"relief_scale": True}), 1.0)
        self.assertEqual(relief_scale.asked({}), 1.0)

    def test_only_a_plain_world_room_is_scaled(self):
        rooms = {"1": room("1", 0, "HILLS", "A Hill", {}), "2": room("2", 1, "HILLS", "A Hill", {})}
        catalogue, overlay, layout = made(rooms, {"1": {"relief_scale": 0.8}, "2": {"relief_scale": 0.8}})
        layout.rects.sizes["2"] = (2.0, 1.0)
        relief_scale.apply(layout, overlay)
        self.assertEqual(layout.rects.scales, {"1": 0.8})


if __name__ == "__main__":
    unittest.main()
