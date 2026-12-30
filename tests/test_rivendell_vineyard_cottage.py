from __future__ import annotations

import json
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace

import numpy as np

from bake.edges import portals
from bake.inputs.hillside_spec import Hillside
from bake.layout_py import overlay_check
from bake.shared.grid import CELL_UNITS
from tools.house_lab import part_mesh
from tools.house_lab import rivendell_landmarks as landmarks
from tools.house_lab import rivendell_vineyard_cottage as cottage

VINEYARD = "mume:14818248"
CLIMB = "mume:11512999"


def read(path: str) -> dict:
    return json.loads((landmarks.ROOT / "data" / path).read_text(encoding="utf-8"))


class VineyardCottage(unittest.TestCase):
    def setUp(self):
        self.catalogue = read("props/imported_pieces.json")["pieces"]
        self.drawn = read("overlays/readings.json")["rooms"]
        self.item, = [item for item in self.drawn[VINEYARD]["hand"] if "rivendell_vineyard_cottage_roof" in item.get("pieces", [])]
        self.bounds = {}
        for key in self.item["pieces"]:
            path = landmarks.ROOT / self.catalogue[key]["path"].removeprefix("res://")
            self.bounds[key] = part_mesh.bounds(part_mesh.read(path))

    def test_exact_pieces_regenerate_closed_at_catalogue_size(self):
        self.assertEqual(overlay_check.exact_hand_error(self.item), "")
        stand_ins = read("render/model_stand_ins.json")["models"]
        with tempfile.TemporaryDirectory() as folder:
            cottage.generate(Path(folder))
            for key, (low, high) in self.bounds.items():
                entry = self.catalogue[key]
                path = landmarks.ROOT / entry["path"].removeprefix("res://")
                self.assertEqual((Path(folder) / path.name).read_bytes(), path.read_bytes(), key)
                mesh = part_mesh.read(path)
                self.assertEqual((part_mesh.open_edges(mesh), part_mesh.turned_away(mesh)), (0, 0), key)
                self.assertEqual(landmarks.floor_clear_lift_for_mesh(mesh), 0.0, key)
                np.testing.assert_allclose(high - low, [entry[axis] for axis in ("width", "height", "depth")], atol=0.0001)
                self.assertEqual(stand_ins[entry["path"]], landmarks.model_stand_in_row(path, entry["stand_in"]))

    def test_timber_gate_uphill_lane_and_railing_remain_clear(self):
        layout = read("overlays/layout_hand.json")
        hill = Hillside(layout["spaces"]["space:rivendell-2"]["hillside"])
        rooms = {key: {"centre": row["local"]["at"][:2], "size": row["size"]["cells"]}
                 for key in (VINEYARD, CLIMB) for row in [layout["rooms"][key]]}
        dims = rooms[VINEYARD]["size"]
        cx, cy = rooms[VINEYARD]["centre"]
        span = portals.hill_flank(SimpleNamespace(of=rooms.get), VINEYARD, CLIMB, "north")
        door_centre = (sum(span) / 2 - 0.5) * dims[0] * CELL_UNITS
        self.assertAlmostEqual(self.item["at"][0] * dims[0], door_centre)
        threshold = dims[1] * CELL_UNITS / 2
        foot_x = cx + door_centre / CELL_UNITS
        threshold_y = hill.floor(VINEYARD, foot_x, cy + dims[1] / 2)
        holder_y = hill.floor(VINEYARD, foot_x, cy + self.item["at"][1] * dims[1] / CELL_UNITS)
        rules = read("props/rules.json")["kinds"]
        boxes = landmarks.exact_item_world_aabbs(self.item, dims, self.bounds, rules, self.catalogue, holder_y)
        rail_start = threshold + min((8 + line["at"][1]) * rooms[CLIMB]["size"][1]
                                     for line in self.drawn[CLIMB]["hand"] if "rivendell_vineyard_railing" in line.get("pieces", []))
        self.assertEqual(len(boxes), len(self.bounds))
        for key, lo, hi in boxes:
            self.assertGreater(lo[0], -dims[0] * CELL_UNITS / 2, key)
            self.assertLess(hi[0], -portals.HILL_PATH_WIDTH / 2, key)
            self.assertLess(-lo[2], rail_start, key)
            if lo[1] > threshold_y + 3.5:
                self.assertLess(lo[0], door_centre)
                self.assertGreater(hi[0], door_centre)
                self.assertGreater(-lo[2], threshold)
            else:
                self.assertTrue(hi[0] < door_centre - 1.6 or lo[0] > door_centre + 1.6, key)
                for x in (lo[0], hi[0]):
                    for z in (lo[2], hi[2]):
                        ground = hill.floor(VINEYARD, cx + x / CELL_UNITS, cy - z / CELL_UNITS)
                        self.assertLessEqual(lo[1], ground + 0.001)
                        self.assertGreater(hi[1], ground + 3.5)
        for t in np.linspace(0, 1, 41):
            point = (t * door_centre, hill.floor(VINEYARD, foot_x, cy + t * dims[1] / 2), -t * threshold)
            self.assertTrue(landmarks.stand_clear_is_free(boxes, point), point)
