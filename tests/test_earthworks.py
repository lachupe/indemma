"""A town's dike from the one line its space states (bake/inputs/earthworks_spec.py): dug in the town's own land
(bake/side_pieces/frame_earthworks.py) and round its picture outside (bake/sockets/socket_bed.py), on made-up towns."""
from __future__ import annotations

import json
import os
import sys
import tempfile
import unittest
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.inputs import earthworks_spec, hand_layers  # noqa: E402
from bake.side_pieces import frame_earthworks as fe, frame_land as fl, side_frames, side_water  # noqa: E402
from bake.sockets import socket_bed  # noqa: E402

DEPTH = 3.0


def row(x, y, storey=0, floor=0.0, sky="open"):
    return [x - 0.5, y - 0.5, 1.0, 1.0, storey, floor, 1.0, "----", sky, "FIELD", "", ""]


def town(**more):
    """A street of three rooms, a bridge at its east end and nothing on the other sides."""
    return dict({"a": row(0, 0), "b": row(1, 0), "c": row(2, 0), "bridge": row(3, 0, floor=0.6), "past": row(4, 0)}, **more)


def works(line=((3, 0), (3, -2), (0, -2), (-2, -2), (-2, 2)), spans=("bridge",)):
    return {"fosse": {"line": [list(p) for p in line], "depth": DEPTH}, "spans": list(spans)}


def axes(land):
    return fl.point_axes(land.west, land.north, *(n // fl.PER for n in reversed(land.height.shape)))


def cut_at(land, x, y):
    px, py = axes(land)
    return float(land.dug[int(np.abs(py - y - 0.5).argmin()), int(np.abs(px - x - 0.5).argmin())])


def inside(land, r):
    px, py = axes(land)
    x0, y0, x1, y1 = fl.lattice_rect(r)
    return np.ix_((py >= y0) & (py <= y1), (px >= x0) & (px <= x1))


def breaks(land, rows, stated, ways=()):
    rects = {rid: fl.lattice_rect(r) for rid, r in rows.items()}
    return fe.breaks(stated, land.dug, rects, ways, *axes(land))


class Dug(unittest.TestCase):
    def test_the_dike_is_whole_along_its_line_and_under_its_bridge(self):
        rows, stated = town(), works()
        land = fl.make(rows, works=stated)
        self.assertEqual(breaks(land, rows, stated), [])
        self.assertGreater(cut_at(land, 3, 0), DEPTH / 2.0, "the dike runs on under the bridge")

    def test_only_a_bridges_ground_is_moved_by_it(self):
        rows = town(under_roof=row(0, -1, sky="roofed"))
        plain, land = fl.make(rows), fl.make(rows, works=works())
        for rid in set(rows) - {"bridge"}:
            self.assertTrue(np.array_equal(plain.height[inside(plain, rows[rid])], land.height[inside(land, rows[rid])]), rid)

    def test_the_dike_is_the_same_under_the_whole_deck_between_houses(self):
        rows = {"house": row(-1, 0, sky="roofed"), "tower": row(-1, 1, sky="roofed"), "bridge": row(0, 0, floor=0.6), "north": row(0, 1), "south": row(0, -1)}
        land = fl.make(rows, works=works(((-0.5, 0), (3, 0))))
        under = land.dug[inside(land, rows["bridge"])]
        self.assertTrue(np.allclose(under[:, 2:], under[:, 2:3], atol=0.5), "neither the house at its end nor the tower at the corner narrows it")
        self.assertAlmostEqual(float(under.max()), DEPTH, places=5)
        self.assertTrue((under[[0, -1]] == 0.0).all(), "both landings stay")
        self.assertTrue((under[:, 0] == 0.0).all(), "and the house's footing")
        self.assertGreater(under[len(under) // 2, 1], DEPTH / 2.0, "the bank before the house falls within the bridge's side")

    def test_a_dike_off_the_bridge_keeps_clear_of_a_house(self):
        rows = town(house=row(1, -2, sky="roofed"))
        land = fl.make(rows, works=works(((3, 0), (3, -3), (-2, -3), (-2, 2))))
        px, py = axes(land)
        near = fe.box_distance(fl.lattice_rect(rows["house"]), *np.meshgrid(px, py)) < fe.BUILDING_CLEAR
        self.assertGreater(fe.BUILDING_CLEAR, fe.ROOM_CLEAR)
        self.assertTrue((land.dug[near] == 0.0).all())
        self.assertTrue((land.dug > 0.0).any())

    def test_the_water_is_never_moved(self):
        rows = town()
        rows["pool"] = row(1, -2)[:9] + ["WATER", "water", ""]
        plain, land = fl.make(rows), fl.make(rows, works=works())
        self.assertTrue(np.array_equal(plain.water, land.water))
        self.assertTrue((land.dug[land.water != 0] == 0.0).all())

    def test_a_road_out_crosses_it_on_whole_ground(self):
        rows, stated = town(), works()
        ways = [("a", "west")]
        self.assertGreater(cut_at(fl.make(rows, works=works(((-1, -2), (-1, 2)), ())), -1, 0), DEPTH / 2.0)
        road = works(((-1, -2), (-1, 2)), ())
        land = fl.make(rows, works=road, ways=ways)
        self.assertEqual(cut_at(land, -1, 0), 0.0)
        self.assertEqual(breaks(land, rows, road, ways), [])

    def test_a_dike_a_room_stops_is_told(self):
        rows = town(house=row(0, -2, sky="roofed"))
        stated = works()
        self.assertTrue(breaks(fl.make(rows, works=stated), rows, stated))

    def test_a_town_that_states_none_is_as_before(self):
        land = fl.make(town())
        self.assertFalse(land.dug_points(land.west, land.north, land.height.shape).any())
        self.assertEqual(land.spans, ())

    def test_the_bridge_is_told_to_the_game(self):
        land = fl.make(town(), works=works())
        self.assertEqual(fl.decode(fl.encode({"town": land}))[1]["town"].spans, ("bridge",))


    def test_no_side_piece_finds_a_footing_over_it_and_a_cellar_under_it_keeps_its_floor(self):
        rows = town()
        land = fl.make(rows, works=works())
        rect = fl.lattice_rect(rows["bridge"])

        def pits(storey, floor):
            ground = side_frames.flat_ground({"r": {"rect": rect, "floor": floor}}, 0, land, storey)
            px, py = fl.point_axes(ground.west, ground.north, ground.wide, ground.deep)
            held = np.ix_((py >= rect[1]) & (py <= rect[3]), (px >= rect[0]) & (px <= rect[2]))
            return ground.closed[held] == side_water.PIT

        self.assertTrue(pits(0, 0.6).any())
        self.assertFalse(pits(-1, 0.0).any())


class Stated(unittest.TestCase):
    def layout(self, spaces):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        with open(os.path.join(folder.name, "layout_hand.json"), "w", encoding="utf-8") as handle:
            json.dump({"spaces": spaces}, handle)
        return folder.name

    def test_a_fosse_with_a_bank_is_not_the_lands(self):
        walled = dict(works(), bank={"line": [[0, 0], [1, 0]], "top": 4})
        self.assertEqual(sorted(earthworks_spec.dikes(self.layout({"space:t": {"earthworks": works()}, "space:w": {"earthworks": walled}, "space:n": {}}))),
                         ["space:t"])

    def test_a_bridge_off_the_map_is_refused(self):
        folder = self.layout({"space:t": {"earthworks": works(spans=("mume:1",))}})
        with mock.patch.object(earthworks_spec.mapxml, "rooms_of", return_value=[]):
            with self.assertRaisesRegex(ValueError, "mume:1"):
                earthworks_spec.on_map("", folder)


class Outside(unittest.TestCase):
    """The town's picture from outside has its dike on the sides the town's own dike closes."""
    ID_OF = {"mume:1": "1", "mume:2": "2"}

    def resolve(self, **more):
        gem = dict({"id": "gem.t", "socket": "land", "gem": "instance_front", "model": "composed:t", "space": "space:t", "rooms": {"mume:1": "away", "mume:2": "away"},
                    "cells": [[1, 0]], "turn": 0, "size": [15.0, 15.0], "base": "pad", "ditch": {"width": 1.2, "depth": 2.0}}, **more)
        self.assertEqual(hand_layers.ditch_spec.ditch_fault(gem["ditch"]), "")
        return socket_bed.resolve([gem], self.ID_OF, {}, {"space:t": works()})

    def test_the_sides_are_those_the_line_closes_either_way_round(self):
        line = works()["fosse"]["line"]
        for stated in (line, line[::-1]):
            self.assertEqual(sorted(earthworks_spec.dike_sides(works(stated))), ["east", "south", "west"])

    def test_a_step_in_the_line_is_no_side(self):
        stepped = works(((3, 0), (3, -4), (-3, -4), (-3, -1), (-2, -1), (-2, 2)))
        self.assertNotIn("north", earthworks_spec.dike_sides(stepped))

    def test_a_ditch_without_a_side_takes_the_towns(self):
        laid, refused = self.resolve()
        self.assertEqual(refused, [])
        self.assertEqual(sorted(laid[0]["ditch"]["side"]), ["east", "south", "west"])

    def test_a_turned_picture_keeps_the_worlds_sides(self):
        laid, _ = self.resolve(turn=90)
        self.assertEqual(sorted(laid[0]["ditch"]["side"]), ["north", "south", "west"])

    def test_a_stated_side_stays(self):
        laid, _ = self.resolve(ditch={"side": "north", "width": 2.0, "depth": 2.0})
        self.assertEqual(laid[0]["ditch"]["side"], "north")

    def test_a_town_without_a_dike_is_refused(self):
        laid, refused = self.resolve(space="space:other")
        self.assertEqual(laid, [])
        self.assertEqual(len(refused), 1)


if __name__ == "__main__":
    unittest.main()
