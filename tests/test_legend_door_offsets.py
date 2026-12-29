import unittest

from bake.layout_py import godot_math as gm
from bake.layout_py import layout_placement, map_layout, space_doors
from bake.layout_py.godot_values import GodotObject, Vector2


class DoorOnlyPortal(unittest.TestCase):
    def front(self, direction, **placement):
        way = {"room": "lane", "dir": direction, "to": "home"}
        rooms = {"lane": {"map_position_enu": [0, 0, 0], "exits": {direction: {"flags": ["EXIT"], "outgoing": ["home"]}}},
                 "home": {"map_position_enu": [1, 0, 0], "exits": {}}}
        layout = map_layout.new(GodotObject("MapCatalogue", {"rooms": rooms, "cells": {}, "server_ids": {}}))
        layout.doors.front_ways["study"] = way
        record = {"claimed": ["home"], "members": ["home"], "front": way,
                  "entry": {"display": "instance", "portals": {"front": {"look": "door", **placement}}}}
        layout.frames.spaces["study"] = record
        layout_placement.put_fit(record, gm.ZERO2, Vector2(-7.5, 0.0), gm.ONE2, 0.0)
        layout_placement.legend_placed(record)
        space_doors.list_portals(layout)
        return map_layout.portals_of(layout, "study")[0]

    def test_only_the_offset_along_the_door_side_reaches_the_opening(self):
        for direction, offset in (("west", [-8.0, 26.25]), ("north", [26.25, 8.0])):
            portal = self.front(direction, offset=offset)
            self.assertEqual(portal["hand_front"], {"along": 26.25})
            self.assertEqual(portal["size"], gm.ZERO2)
            self.assertTrue(portal["inside"])

    def test_automatic_doors_and_old_house_footprints_leave_the_opening_centred(self):
        self.assertNotIn("hand_front", self.front("west"))
        self.assertNotIn("hand_front", self.front("south", at=[-3.0, -2.0], size=[1.0, 1.0]))


class LaneHouse(unittest.TestCase):
    def house(self, at, size=(1, 1), taken=False):
        from tests.test_layout_py_placement import LegendHouseTest
        layout, sky = LegendHouseTest().prepared({"lane": (0, 0, 0), "home": (1, 0, 0)}, {})
        layout.frames.frame_of.update({"lane": "town", "home": "study"})
        layout.rects.sizes["lane"] = Vector2(1.0, 6.0)
        way = {"room": "lane", "dir": "east", "to": "home"}
        layout.doors.front_ways["study"] = way
        layout.rooms["lane"]["exits"]["east"] = {"flags": ["EXIT"], "outgoing": ["home"]}
        record = {"id": "study", "icon": "house", "parent": "town", "front": way, "front_level": 0,
                  "claimed": ["home"], "members": ["home"], "box": {"low": gm.ZERO3I, "high": gm.ZERO3I},
                  "entry": {"display": "instance", "portals": {"front": {"look": "door", "at": at, "size": list(size)}}}}
        layout.frames.spaces["study"] = record
        if taken:
            layout.claimed.rects["town"] = [{"level": 0, "space": "other", "rect": gm.rect2(Vector2(0.5, 1.5), gm.ONE2)}]
        layout_placement.place(layout, record, sky)
        layout_placement.legend_placed(record)
        space_doors.list_portals(layout)
        return map_layout.portals_of(layout, "study")[0]

    def test_house_and_door_follow_the_same_point_on_a_long_lane(self):
        portal = self.house([1.0, 1.75])
        self.assertEqual(portal["at"], Vector2(1.0, 1.75))
        self.assertEqual(portal["size"], gm.ONE2)
        self.assertEqual(portal["hand_front"], {"along": 28.0})

    def test_misaligned_oversized_and_occupied_plots_stay_private_doors(self):
        for portal in (self.house([1.5, 1.75]), self.house([1.0, 2.5]), self.house([1.0, 1.75], (2, 1)),
                       self.house([1.0, 1.75], taken=True)):
            self.assertTrue(portal["inside"])
            self.assertEqual(portal["size"], gm.ZERO2)
            self.assertNotIn("hand_front", portal)
