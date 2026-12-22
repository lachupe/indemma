import sys
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from bake.ways import way_records
from bake.edges import kit_face, way_sides
from bake.side_pieces import way_clear
from tests.test_door_local_parity import world_of
from tests.test_edges_sides import edge


class WalkOpenings(unittest.TestCase):
    def setUp(self):
        self.step = world_of({
            "1": {"cell": [0, 0, 0], "size": [1, 3], "exits": {"east": "2"}},
            "2": {"cell": [1, 0, 0], "size": [1, 2], "centre": [1, 0.5], "exits": {"west": "1"}},
        })

    def test_both_faces_use_the_middle_of_the_overlap(self):
        for kind in ("cleft", "ford", "gap"):
            row = way_sides.row(self.step, edge(way_kind=kind))
            a, b = [row["faces"][f]["window"] for f in ("a", "b")]
            self.assertAlmostEqual(a["at"][1] * 3, 8, delta=0.002)
            self.assertEqual(b["at"], [-8, 0])
            self.assertEqual(a["width"], b["width"])
            self.assertGreaterEqual(a["width"], way_clear.CLEAR_WAY)

    def test_narrow_model_cannot_redefine_the_walk(self):
        for kind in ("cleft", "gap", "ford"):
            for width in (1.45, 2, 2.2):
                record = edge(way_kind=kind, doorway={"opening": {"width": width, "height": 3}})
                with self.assertRaisesRegex(ValueError, "below walk clearance"):
                    way_sides.row(self.step, record)

    def test_optional_gate_is_omitted_if_its_measured_opening_is_too_small(self):
        stands = {"kit": "rock", "own": False, "piece": "gate", "file": "rock/gate"}
        with patch.object(kit_face, "family_of", return_value="natural"), \
                patch.object(kit_face, "way_piece", return_value=stands), \
                patch.object(kit_face, "piece_in", return_value="gate"), \
                patch.object(kit_face.doorway_openings, "of", return_value={"width": 2, "height": 3}):
            record = edge(way_kind="cleft", doorway_prop={"dropped": True})
            record["doorway"] = kit_face.doorway(record)
            self.assertFalse(record["doorway"]["file"])
            row = way_sides.row(self.step, record)
            self.assertEqual(row["frame"]["kind"], "none")
            self.assertEqual(row["faces"]["a"]["window"]["width"], way_clear.CLEAR_WAY)
            with self.assertRaisesRegex(ValueError, "below walk clearance"):
                kit_face.doorway(dict(record, arch={"kind": "stone"}))

    def test_shell_measurement_cannot_silently_shrink_a_gap(self):
        row = way_sides.row(self.step, edge(way_kind="gap"))
        doc = {"sides": {"rows": {row["key"]: row}}}
        with self.assertRaisesRegex(ValueError, "below walk clearance"):
            way_records.set_shell_windows(doc, {(row["key"], "a"): 2.2})
        self.assertEqual(row["faces"]["a"]["window"]["width"], way_clear.CLEAR_WAY)

    def test_impossible_overlap_fails_before_placing_a_window(self):
        step = world_of({
            "1": {"cell": [0, 0, 0], "exits": {"east": "2"}},
            "2": {"cell": [1, 1, 0], "centre": [1, 0.9], "exits": {"west": "1"}},
        })
        with self.assertRaisesRegex(way_sides.BadRow, "exceeds shared stretch"):
            way_sides.row(step, edge(way_kind="cleft"))

    def test_physical_door_is_not_a_natural_gap(self):
        opening = {"width": 1.45, "height": 3, "depth": 0.8, "shape": "arch"}
        row = way_sides.row(self.step, edge(way_kind="door", doorway={"opening": opening}))
        self.assertEqual(row["faces"]["a"]["window"]["width"], 1.45)
