"""FIX.380 (ADRs 0023, 0044): a space's display when no hand states one is one rule, LayoutPlacement.auto_display(), on both sides
(tests/auto_display_smoke.gd reads the same rows). A space whose rooms fit at full size is drawn in place at full size; a space
entered up or down, or laid over more than one storey, is an instance below full fit, never a miniature; a miniature only where a
level space of one storey must squeeze."""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.layout_py import layout_placement  # noqa: E402
from bake.layout_py.godot_values import Vector3i  # noqa: E402

FIXTURE = os.path.join(ROOT, "tests", "fixtures", "parity", "auto_display.json")


def rows():
    with open(FIXTURE, encoding="utf-8") as handle:
        return json.load(handle)["rows"]


class AutoDisplay(unittest.TestCase):
    def test_rows(self):
        for row in rows():
            self.assertEqual(layout_placement.auto_display(row["scale"], row["floor"], row["vertical"], row["storeys"], row["in_instance"],
                                                           row["hand_size"]), row["display"], row["case"])

    def test_ancestors(self):
        with open(FIXTURE, encoding="utf-8") as handle:
            ancestors = json.load(handle)["ancestors"]
        for row in ancestors:
            self.assertEqual(layout_placement.under_instance(row["displays"]), row["inside"], row["case"])

    def test_a_hand_size_never_turns_to_over_storeys(self):
        for storeys, vertical in ((1, True), (2, False), (4, True)):
            for step in range(0, 101):
                self.assertNotEqual(layout_placement.auto_display(step / 100.0, 0.25, vertical, storeys, False, True),
                                    layout_placement.OVER_STOREYS)

    def test_no_vertical_or_storeyed_space_below_full_fit_is_a_miniature(self):
        for storeys, vertical in ((1, True), (2, False), (4, True)):
            for step in range(0, 100):
                scale = step / 100.0
                self.assertNotEqual(layout_placement.auto_display(scale, 0.0, vertical, storeys, False, False), "miniature", (scale, vertical, storeys))

    def test_an_instance_is_never_split(self):
        for storeys, vertical in ((1, True), (2, False)):
            for step in range(25, 100):
                self.assertEqual(layout_placement.auto_display(step / 100.0, 0.25, vertical, storeys, True, False), "miniature")

    def test_full_fit_is_drawn_whole_whatever_the_floor(self):
        for vertical in (True, False):
            for storeys in (1, 2, 5):
                self.assertEqual(layout_placement.auto_display(1.0, 2.0, vertical, storeys, False, False), "miniature")

    def test_storeys_come_from_the_laid_box(self):
        record = {"box": {"low": Vector3i(3, -4, -2), "high": Vector3i(5, -4, 0)}}
        self.assertEqual(layout_placement.laid_storeys(record), 3)
        record = {"box": {"low": Vector3i(3, -4, 1), "high": Vector3i(9, 2, 1)}}
        self.assertEqual(layout_placement.laid_storeys(record), 1)


class LaidDisplays(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from bake.layout_rooms import solve
        from bake.shared import paths
        cls.layout = None
        if os.path.isdir(paths.map_path()):
            cls.layout = solve.lay_out(paths.map_path(), {}, None, solve.PROPS_LAYER, project=ROOT).state.layout

    def setUp(self):
        if self.layout is None:
            self.skipTest("no map seed")

    def test_no_auto_space_up_down_or_over_storeys_is_squeezed_into_a_miniature(self):
        from bake.layout_py import map_layout
        wrong = []
        for sid, record in self.layout.frames.spaces.items():
            if record.get("display") != "miniature" or record.get("display_by") == "hand" or "scale" in record.get("entry", {}):
                continue
            if record.get("footprint_by") == "hand" or float(record.get("scale", 1.0)) >= layout_placement.FULL_FIT:
                continue
            if layout_placement.in_instance(self.layout, record):
                continue
            vertical = str(record.get("front", {}).get("dir", "")) in map_layout.VERTICAL
            if vertical or layout_placement.laid_storeys(record) > 1:
                wrong.append("%s (%s, scale %.3f)" % (sid, record.get("display_by"), float(record["scale"])))
        self.assertEqual(wrong, [], "auto miniatures below full fit entered up or down or over storeys")

    def test_a_settlement_drawn_as_its_model_on_a_fitted_footprint_is_centred_on_its_way(self):
        from bake.layout_py import map_layout, space_doors
        aside = []
        for sid, record in self.layout.frames.spaces.items():
            direction = str(record.get("front", {}).get("dir", ""))
            if record.get("display") != "portal" or record.get("icon") not in map_layout.SETTLED_ICONS or record.get("inside"):
                continue
            if not str(record.get("footprint_by", "")).startswith("fit") or direction in map_layout.VERTICAL:
                continue
            if space_doors.front_look(record) == "none":
                continue
            along = record["front_fit"]["toward"][1 if direction in ("east", "west") else 0]
            if abs(along) > 0.001:
                aside.append("%s (%s, %.1f aside)" % (sid, record.get("display_by"), along))
        self.assertEqual(aside, [])

    def test_no_space_inside_an_instance_is_made_an_instance_of_its_own_by_storeys(self):
        split = [sid for sid, record in self.layout.frames.spaces.items()
                 if record.get("display_by") == layout_placement.OVER_STOREYS and layout_placement.in_instance(self.layout, record)]
        self.assertEqual(split, [])

    def test_a_hand_footprint_or_scale_is_never_overruled_by_storeys(self):
        overruled = [sid for sid, record in self.layout.frames.spaces.items()
                     if record.get("display_by") == layout_placement.OVER_STOREYS
                     and (record.get("footprint_by") == "hand" or "scale" in record.get("entry", {}))]
        self.assertEqual(overruled, [])


if __name__ == "__main__":
    unittest.main()
