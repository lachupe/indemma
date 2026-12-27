"""Fixture surface hydration and ground adapter consistency across disk and in-memory surfaces."""
from __future__ import annotations

import base64
import os
import sys
import tempfile
import unittest
import zlib
from unittest import mock

import numpy as np

TESTS = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.dirname(TESTS), TESTS]
from test_layout_land_input import made_land  # noqa: E402

from bake.layout_py import world_surface as ws  # noqa: E402
from bake.shared import game_rows  # noqa: E402
from bake.tools import room_facts_fixture  # noqa: E402


def hall(x, side, far):
    return {"name": "Hall", "map_position_enu": [x, 0, 0], "fields": {"terrain": "BUILDING"}, "exits": {side: {"outgoing": [far], "flags": ["EXIT"]}}}


class FixtureEdges(unittest.TestCase):
    def test_a_made_up_map_with_a_layout_state_gets_its_edge_table(self):
        given = {"rooms": {"1": hall(0, "east", "2"), "2": hall(1, "west", "1")}, "layout_state": {"layout": {"paths_drawn": True}}}
        edges = {edge["key"]: edge for edge in room_facts_fixture.edge_table(given)["edges"]}
        self.assertEqual(edges["1:east|2:west"]["way_kind"], "open")


class FixtureSurfaceCuts(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        ws.pack_cached.cache_clear()

    def side_banks(self):
        path = os.path.join(self.tmp.name, "side_banks.var")
        with open(path, "wb") as handle:
            handle.write(game_rows.file_of(ws.SIDE_BANKS, {"schema": 1, ws.BANKS_TABLE: {}}))
        return path

    def test_in_memory_surface_preserves_cuts_under_mume_cuts_off(self):
        fine = np.full((8, 8), 3.0, dtype="<f2")
        cuts = np.zeros((8, 8), dtype=np.uint8)
        cuts[2, 3] = 1
        spec = {
            "west": 0, "east": 0, "south": 0, "north": 0, "width": 1, "height": 1, "texels": 2,
            "fine": {"width": 8, "height": 8, "data": base64.b64encode(zlib.compress(fine.tobytes())).decode("ascii")},
            "cuts": {"width": 8, "height": 8, "data": base64.b64encode(zlib.compress(cuts.tobytes())).decode("ascii")},
            "land_cells": {"west": 0, "north": 0, "width": 1, "height": 1,
                           "bits": base64.b64encode(zlib.compress(bytes([ws.LandCellFacts.LAND]))).decode("ascii")},
            "side_banks_path": self.side_banks(),
        }
        with mock.patch.dict(os.environ, {"MUME_CUTS": "off"}):
            surface = room_facts_fixture._surface_of_doc(spec)
            self.assertIsNotNone(surface.cuts)
            self.assertEqual(int(surface.cuts.bytes2d()[2, 3, 0]), 1)
            ground = room_facts_fixture.land_of({"surface": spec}, self.tmp.name)
            self.assertIsNotNone(ground.cuts)
            self.assertEqual(int(ground.cuts[2, 3]), 1)

    def test_disk_land_adapter_reloads_under_mume_cuts_off_and_keeps_attached_surface_cuts(self):
        land_dir = made_land(os.path.join(self.tmp.name, "land"), land={(2, 0): 3.0})
        with mock.patch.dict(os.environ, {"MUME_CUTS": "on"}):
            with_cuts = room_facts_fixture.land_of({}, self.tmp.name, land=land_dir)
            self.assertIsNotNone(with_cuts.cuts)
            attached = ws.WorldSurface.of_folder(land_dir)
            self.assertIsNotNone(attached.cuts)
        with mock.patch.dict(os.environ, {"MUME_CUTS": "off"}):
            without_cuts = room_facts_fixture.land_of({}, self.tmp.name, land=land_dir)
            self.assertIsNone(without_cuts.cuts)
            reused = room_facts_fixture.land_of({}, self.tmp.name, land=land_dir, surface=attached)
            self.assertIsNotNone(reused.cuts)

    def test_grid_sampler_round_trips_land_cells_and_side_banks(self):
        from bake.layout_py import ground_choice, land_read, map_catalogue
        from bake.layout_py.godot_values import Vector3i
        land_dir = os.path.join(self.tmp.name, "sampled_land")
        os.makedirs(land_dir)
        bits = bytes([ws.LandCellFacts.LAND, ws.LandCellFacts.SEA, 0, ws.LandCellFacts.LAND])
        with open(os.path.join(land_dir, ws.LAND_CELLS), "wb") as handle:
            handle.write(zlib.compress(bits))
        sampler = room_facts_fixture.GridSampler({
            "box": [0, 1, 0, 1],
            "rows": [[1.0, 2.0], [3.0, 4.0]],
            "land_folder": land_dir,
            "banks": {"1": ["", "", "rock", ""]},
        })
        layout = map_catalogue.Catalogue.of_rooms({"1": {"name": "A", "map_position_enu": [0, 0, 0], "fields": {}, "exits": {}}}).godot({}).props["layout"]
        ground_choice.attach_sampler(layout, sampler)
        self.assertIsNotNone(layout.ground.land.land_cells)
        self.assertIsNotNone(layout.ground.land.side_banks)
        self.assertTrue(land_read.cell_land(layout, Vector3i(0, 1, 0)))
        self.assertTrue(land_read.cell_sea(layout, Vector3i(1, 1, 0)))
        self.assertEqual(land_read.side_bank(layout, "1", 2), "rock")
        self.assertEqual(land_read.side_bank(layout, "1", 0), "")


if __name__ == "__main__":
    unittest.main()
