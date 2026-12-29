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
