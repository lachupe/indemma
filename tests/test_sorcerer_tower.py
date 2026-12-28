from __future__ import annotations

import json
import unittest
from types import SimpleNamespace

import numpy as np

from tests.test_house_framing import drawn, hidden_spots, solid_of
from tools import house_drawers
from tools.house_lab import bree_crowns, bree_small
from tools.house_lab.gate_tower import box_of
from tools.house_lab.sorcerer_tower import BALCONY, BASE


class SorcererTower(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.crowns = json.loads(bree_crowns.OUT_PATH.read_text())["crowns"]
        cls.plan = cls.crowns[BASE]

    def test_one_crown_covers_the_down_only_balcony_at_its_stacked_position(self):
        plan = self.plan
        self.assertNotIn(BALCONY, self.crowns)
        self.assertEqual(plan["rooms"], [BASE])
        self.assertEqual(plan["upper_rooms"], [BALCONY])
        stack = {"rooms": [BASE, BALCONY], "cells": [(0, 0, 0), (0, 0, 1)]}
        exits = {"down": {"target": BASE}}
        world = SimpleNamespace(bree={BASE: plan}, fornost={}, room_crowns={}, plot_rooms=set(), clusters={BASE: stack},
                                rooms={BALCONY: {"sky": "roofed", "exits": exits}})
        self.assertEqual(house_drawers.kit_rooms(world), {BASE, BALCONY})
        exits["west"] = {"target": "other"}
        self.assertEqual(house_drawers.kit_rooms(world), {BASE})
        del exits["west"]
        for cell in ((0, 1, 1), (0, 0, 0), (0, 0, 2)):
            stack["cells"][1] = cell
            self.assertEqual(house_drawers.kit_rooms(world), {BASE})

    def test_garden_arch_stands_outside_the_live_opening(self):
        frame = self.plan["frames"][BASE]["east"]
        x, north, width, height = frame["way"]
        stones = [self.plan["miniature_ground"][i] for i in frame["rows"]]
        arch = [p for p in stones if p["key"].startswith("garden/")]
        low, high = box_of(arch)
        self.assertGreater(low[0], x)
        self.assertGreater(high[1], height)
        self.assertLess(high[1], self.plan["wall_top"])
        self.assertAlmostEqual((low[2] + high[2]) / 2, -north)
        for stone in arch:
            lo, hi = box_of([stone])
            self.assertTrue(lo[1] >= height or hi[2] <= -north - width / 2 or lo[2] >= -north + width / 2)
        foot = [p for p in stones if p["part"] == "base_course"]
        self.assertAlmostEqual(box_of(foot)[1][1], 5 * 0.3048)

    def test_the_balcony_projects_under_cover_with_an_open_view(self):
        pieces = self.plan["placements"]
        deck = [p for p in pieces if p["key"].startswith("gallery/floor")]
        low, high = box_of(deck)
        self.assertLess(low[0], -8)
        roof = [p for p in pieces if p["layer"] == "roof"]
        self.assertLess(box_of(roof)[0][0], low[0])
        eye = high[1] + 1.65
        for p in pieces:
            lo, hi = box_of([p])
            if lo[0] < -7 and lo[1] < eye < hi[1]:
                self.assertFalse(lo[2] < 0 < hi[2], p["key"])
        rails = [p for p in pieces if p["key"].startswith("gallery/rail")]
        self.assertGreater(box_of(rails)[1][1], high[1] + 1)

    def test_exposed_timbers_have_all_faces_and_bear_at_both_ends(self):
        pieces = self.plan["placements"]
        for name, support in (("gallery/post/", ("gallery/floor/", "gallery/lintel/")),
                              ("gallery/lintel/", ("gallery/post/",)),
                              ("gallery/rail/", ("gallery/post/",)),
                              ("lantern/post/", ("spire/tower_band/",))):
            timbers = [p for p in pieces if p["key"].startswith(name)]
            self.assertTrue(timbers, name)
            bearings = [solid_of(p) for p in pieces if p["key"].startswith(support)]
            for timber in timbers:
                self.assertEqual(hidden_spots(timber), [], timber["key"])
                turn, origin, half = drawn(timber)
                axis = np.argmax(half)
                for hand in (-1, 1):
                    end = origin + hand * turn[:, axis] * half[axis]
                    self.assertTrue(any(np.all(planes @ end <= limits + 0.001) for _, planes, limits in bearings),
                                    (timber["key"], hand))

    def test_the_tower_wears_the_kits_scanned_materials_in_their_own_tones(self):
        scans = json.loads((bree_crowns.ROOT / "data/house_kit/materials.json").read_text())["materials"]
        own = [p for p in self.plan["placements"] + self.plan["miniature_ground"]
               if p["key"].split("/")[0] in ("gallery", "spire", "lantern", "garden")]
        self.assertTrue(own)
        for p in own:
            self.assertTrue(p["material"] == "glass" or scans[p["material"]].get("layer"), p["key"])
            self.assertIn(p.get("colour", ""), ("", self.plan["finish"]["colour"]), p["key"])

    def test_rail_and_arch_fit_a_grown_person(self):
        pieces = self.plan["placements"]
        deck = box_of([p for p in pieces if p["key"].startswith("gallery/floor")])[1][1]
        rail = box_of([p for p in pieces if p["key"].startswith("gallery/rail")])[1][1] - deck
        self.assertTrue(0.9 <= rail <= 1.2, rail)
        lintel = box_of([p for p in pieces if p["key"].startswith("gallery/lintel")])[0][1] - deck
        self.assertGreater(lintel, 2.1)
        _, _, width, height = self.plan["frames"][BASE]["east"]["way"]
        self.assertTrue(1.2 <= width <= 2.4 and 2.1 <= height <= 3.2, (width, height))

    def test_distant_forms_keep_a_peak_clear_of_the_shoulder(self):
        shape = self.plan["spire"]
        self.assertGreater(shape["tip"], shape["lantern"])
        summary = dict(x0=-8, x1=8, z0=-8, z1=8, y0=0, wall=np.ones(3), roof=np.ones(3), spire=shape)
        for far in (True, False):
            mesh = bree_small.MeshBuilder()
            bree_small.add_spire(mesh, summary, far)
            self.assertEqual(max(v[1] for v in mesh.verts), shape["tip"])
            self.assertTrue(all(x == z == 0 for x, y, z in mesh.verts if y == shape["tip"]))
