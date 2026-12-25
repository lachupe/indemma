"""A town's dike from the one line its space states (bake/inputs/earthworks_spec.py): dug in the town's own land
(bake/side_pieces/frame_earthworks.py) and round its picture outside (bake/sockets/socket_bed.py), on made-up towns."""
from __future__ import annotations

import json
import os
import sys
import tempfile
import unittest
from types import SimpleNamespace
from typing import ClassVar
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.edges import edge_pieces  # noqa: E402
from bake.inputs import earthworks_spec, hand_layers  # noqa: E402
from bake.planes import face_kinds as fk  # noqa: E402
from bake.side_pieces import frame_earthworks as fe  # noqa: E402
from bake.side_pieces import frame_land as fl
from bake.side_pieces import side_frames, side_water
from bake.sockets import socket_bed  # noqa: E402

DEPTH = 3.0


def row(x, y, storey=0, floor=0.0, sky="open"):
    return [x - 0.5, y - 0.5, 1.0, 1.0, storey, floor, 1.0, "----", sky, "FIELD", "", ""]


def town(**more):
    """A street of three rooms, a bridge at its east end and nothing on the other sides."""
    return dict({"a": row(0, 0), "b": row(1, 0), "c": row(2, 0), "bridge": row(3, 0, floor=0.6), "past": row(4, 0)}, **more)


def works(line=((3, 0), (3, -2), (0, -2), (-2, -2), (-2, 2)), spans=("bridge",), earth=True):
    return {"fosse": dict({"line": [list(p) for p in line], "depth": DEPTH}, **({"earth": True} if earth else {})), "spans": list(spans)}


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

    def test_a_landing_keeps_the_ground_a_deck_ends_on_and_the_dike_its_depth_beside_it(self):
        rows = {"bridge": row(0, 0, floor=0.6), "road": [0.0, 0.5, 0.5] + row(0, 1)[3:], "south": row(0, -1)}
        stated = dict(works(((-0.25, 2), (-0.25, 0), (3, 0))), landings=[[-0.22, 0.43, 0.0, 0.7]])
        land = fl.make(rows, works=stated)
        self.assertGreater(cut_at(fl.make(rows, works=works(((-0.25, 2), (-0.25, 0), (3, 0)))), -0.1875, 0.5625), 0.0, "without it the deck's end is dug away")
        px, py = axes(land)
        held = np.ix_((py >= 0.93) & (py <= 1.2), (px >= 0.28) & (px <= 0.5))
        self.assertGreater(land.dug[held].size, 0)
        self.assertTrue((land.dug[held] == 0.0).all())
        self.assertAlmostEqual(cut_at(land, -0.3125, 0.5625), DEPTH, places=5)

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
        rows = town()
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
            self.assertTrue(np.allclose(ground.fine[held], floor, atol=1e-6), "the bridge's own floor stays its deck: a wall beside it stands level")
            return ground.closed[held] == side_water.PIT

        self.assertTrue(pits(0, 0.6).any())
        self.assertFalse(pits(-1, 0.0).any())


    def test_the_ground_past_a_bridge_lies_at_its_approaches(self):
        rows = town()
        land = fl.make(rows, works=works())
        before = land.height + land.dug
        for r in rows.values():
            before[inside(land, r)] = 0.0
        self.assertLess(float(before.max()), 0.3, "the deck stands 0.6 over the open land, which does not climb to it")

    def test_the_dug_ground_is_bare_soil(self):
        rows = town()
        for r in rows.values():
            r[9] = "ROAD"
        land = fl.make(rows, works=works())
        self.assertEqual(set(land.cover[land.dug > 0.0].tolist()), {fl.ground_layer("")})

    def test_the_dug_dry_ground_takes_the_dike_family_and_nothing_else_does(self):
        rows = town()
        land, plain = fl.make(rows, works=works()), fl.make(rows)
        dug = land.dug > 0.0
        dry = dug & (land.kind == fl.OPEN) & (land.water == 0)
        self.assertTrue(dry.any())
        self.assertEqual(set(land.face[dry].tolist()), {fl.DIKE_FACE}, "every dry dug point is the dike's")
        kept = ~dug & (land.kind == plain.kind)
        self.assertTrue((land.face[kept] == plain.face[kept]).all(), "past the dug ground no face changes")
        self.assertFalse((plain.face == fl.DIKE_FACE).any(), "a town that states no works has no dike face")

    def test_a_fosse_that_does_not_say_earth_keeps_its_natural_faces(self):
        rows = town()
        land, plain = fl.make(rows, works=works(earth=False)), fl.make(rows)
        self.assertTrue((land.dug > 0.0).any())
        self.assertFalse((land.face == fl.DIKE_FACE).any())
        kept = (land.kind == plain.kind) & (land.dug == 0.0)
        self.assertTrue((land.face[kept] == plain.face[kept]).all())

    def test_only_the_places_whose_data_says_an_earth_dike_reach_the_dike_family(self):
        stated = earthworks_spec.read()
        earth = sorted(space for space, said in stated.items() if (said.get("fosse") or {}).get("earth"))
        self.assertEqual(earth, ["space:bree"])
        self.assertNotIn("earth", (stated["space:lorien"]["fosse"]))

    def test_the_dike_family_comes_after_every_family_a_natural_face_can_take(self):
        self.assertEqual(fl.FAMILIES[: len(fk.KINDS)], tuple(fk.KINDS))
        self.assertEqual(fl.FAMILIES[fl.DIKE_FACE - 1], fl.DIKE)
        self.assertNotIn(fl.DIKE, fk.KINDS)
        self.assertEqual(fl.DIKE_FACE, len(fk.KINDS) + 1)


class Store:
    """A piece store as side_keys.Memo.by_view() is asked: a frame is made again only where its view changed."""
    portal = None

    def __init__(self):
        self.held = {}

    def by_view(self, _step, keys, compute, view=None, **_more):
        for key in keys:
            if self.held.get(key, (None,))[0] != view(key):
                self.held[key] = (view(key), compute([key])[key])
        return {key: self.held[key][1] for key in keys}


class Made(unittest.TestCase):
    """The stated works reach the land of their town, through the store too, and the release stops where they do not."""

    def table(self, **more):
        return {"frames": {"space:t": {"rooms": town(**more)}, "space:u": {"rooms": town()}}, "edges": [], "schema": edge_pieces.SCHEMA}

    def test_every_town_gets_its_own_works(self):
        lands = fl.make_all(self.table(), works={"space:t": works()})
        self.assertTrue((lands["space:t"].dug > 0.0).any())
        self.assertIsNone(lands["space:u"].dug)
        self.assertEqual(fl.dike_faults({"space:t": works()}, lands, self.table(), {}), [])

    def test_a_kept_land_is_made_again_when_its_works_change(self):
        store, table = Store(), self.table()
        deeper = works()
        deeper["fosse"]["depth"] = DEPTH + 1.0
        depths = []
        for stated in ({}, {"space:t": works()}, {"space:t": deeper}):
            dug = fl.make_all(table, memo=store, works=stated)["space:t"].dug
            depths.append(0.0 if dug is None else round(float(dug.max()), 3))
        self.assertEqual(depths, [0.0, DEPTH, DEPTH + 1.0])

    def faults(self, table, stated, laid=None, facts=None):
        return fl.dike_faults({"space:t": stated}, fl.make_all(table, works={"space:t": stated if laid is None else laid}), table, facts or {})

    def test_a_dike_never_dug_is_told_with_its_town(self):
        table = self.table()
        self.assertEqual(len(fl.dike_faults({"space:t": works()}, fl.make_all(table), table, {})), 1)
        self.assertIn("space:t", fl.dike_faults({"space:t": works()}, fl.make_all(table), table, {})[0])
        self.assertEqual(len(fl.dike_faults({"space:gone": works()}, {}, table, {})), 1)

    def test_a_stopped_dike_is_told_with_the_room_that_stops_it(self):
        told = self.faults(self.table(house=row(0, -2, sky="roofed")), works(), facts={"house": {"name": "A House"}})
        self.assertTrue(told)
        self.assertTrue(all("space:t" in line for line in told))
        self.assertIn("house A House", " ".join(told))

    def test_a_bridges_middle_is_asked_for_at_the_lines_end_too(self):
        beyond = works(((4, -1), (3, -2), (0, -2), (-2, -2), (-2, 2)))
        told = self.faults(self.table(), beyond)
        self.assertEqual(len(told), 1)
        self.assertIn("by bridge", told[0])

    def test_a_bridge_of_another_town_is_told(self):
        self.assertIn("elsewhere", self.faults(self.table(), works(spans=("elsewhere",)))[0])

    def test_the_side_stage_hands_the_works_to_the_land_and_keeps_what_is_wrong(self):
        table, stated, told, given = self.table(), {"space:t": works()}, [], []
        blank = fl.make_all(table)
        hand = dict.fromkeys(("hand_sides", "sea_cliffs"), mock.DEFAULT)
        with mock.patch.object(side_frames.pw, "load_world", return_value={"rooms": {}}), mock.patch.multiple(side_frames.side_hand, **hand), \
                mock.patch.object(side_frames.landform_field, "hill_and_dry", return_value=(set(), {})), \
                mock.patch.object(side_frames.way_records, "sides", return_value={}), mock.patch.object(side_frames, "lay_frames", return_value=[]), \
                mock.patch.object(earthworks_spec, "on_map", return_value=stated), \
                mock.patch.object(fl, "run", side_effect=lambda *_args, works, **_named: given.append(works) or blank):
            side_frames.lay("", table, "", "", town={}, land=("", None, {}), dikes=told)
        self.assertEqual(given, [stated])
        self.assertEqual(len(told), 1)

    def test_the_side_stage_told_by_hand_stops_on_a_dike_too(self):
        from bake.side_pieces import side_pieces
        codes = []
        for told in ([], ["space:t: its dike is whole ground by 7 A House"]):
            made = ({"dikes": told, "failures": {}}, [], "")
            with mock.patch.object(side_pieces, "stage", return_value=made), mock.patch("bake.cave_shell.shell_members.shell_record"), \
                    mock.patch("bake.people.people_pieces.stored_ids"), mock.patch("builtins.print"):
                codes.append(side_pieces.main(["--map", ""]))
        self.assertEqual(codes, [0, 1])

    def test_the_sides_of_a_town_know_whether_its_land_is_dug(self):
        from bake.side_pieces import side_pieces
        table, told = self.table(), {}
        table["edges"] = [{"a": "a", "b": "", "dir_a": "north", "dir_b": "", "kind": "closed", "key": "a:north|", "closure_a": {"kind": "none"}}]
        facts = {r: {"x": 0, "y": 0, "z": 0, "terrain": "FIELD", "region": "r", "name": "A Street", "text": ""} for r in town()}
        run = side_pieces.run
        for stated in ({}, {"space:t": works()}):
            with mock.patch.object(side_pieces, "run", side_effect=lambda world, *a, stated=stated, **k: (told.setdefault(bool(stated), world["diked"]) and None) or run(world, *a, **k)):
                side_frames.lay_frames(side_frames.pw.make_world(facts), dict(table, frames={"space:t": table["frames"]["space:t"]}),
                                       lands=fl.make_all(table, works=stated))
        self.assertEqual(told, {False: False, True: True})

    def test_a_side_whose_line_the_dike_takes_keeps_no_course(self):
        rows = town()
        land = fl.make(rows, works=works())
        here = {"b": {"rect": fl.lattice_rect(rows["b"])}}
        own = {"a": "b", "b": "", "dir_a": "south", "key": "own"}
        taken, half = dict(own, key="taken", stretch=[[0.5, -1.5], [2.5, -1.5]]), dict(own, key="half", stretch=[[1.5, -1.5], [1.5, 1.0]])
        edges = {e["key"]: e for e in (own, taken, half)}
        sides = {key: {"blocker": "fence"} for key in edges}
        self.assertEqual(side_frames.drop_keys(edges, sides, edges, here, land=land), {"taken"})
        self.assertEqual(side_frames.drop_keys(edges, sides, edges, here, land=fl.make(rows)), set())

    def test_a_side_half_over_the_dike_is_the_dikes(self):
        edge = {"a": "b", "b": "", "dir_a": "south", "key": "own", "stretch": [[0.0, 0.0], [1.0, 0.0]]}
        for share, taken in ((4, True), (3, False)):
            dug = np.zeros((16, 8))
            dug[:, :share] = DEPTH
            land = SimpleNamespace(west=0.0, north=0.0, dug=dug)
            self.assertEqual(side_frames.over_dike({"b": {"rect": (0.0, 0.0, 1.0, 1.0)}}, edge, land), taken)

    def test_the_release_stops_and_names_the_place(self):
        from bake.side_pieces import side_pieces
        made = ({"dikes": ["space:t: its dike is whole ground by 7 A House"], "failures": {}}, [], "")
        with mock.patch.object(side_pieces, "stage", return_value=made), mock.patch("bake.cave_shell.shell_members.read"), \
                mock.patch("bake.people.people_pieces.stored_ids"), self.assertRaisesRegex(SystemExit, "space:t.*A House"):
            side_pieces.extras("", "", "", ways_store="none")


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
        with mock.patch.object(earthworks_spec.mapxml, "rooms_of", return_value=[]), self.assertRaisesRegex(ValueError, "mume:1"):
            earthworks_spec.on_map("", folder)


class Outside(unittest.TestCase):
    """The town's picture from outside has its dike on the sides the town's own dike closes."""
    ID_OF: ClassVar[dict] = {"mume:1": "1", "mume:2": "2"}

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
