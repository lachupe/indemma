"""FIX.795 (steps 1 and 2): every way up or down is placed ONCE, by the rules (WayRules, run by bake/steps/bake_ways.gd), into the way records
(data/world/ways.json.gz); the game and the bake's Python stages read them (WayRecords, bake/way_records.py). Forbidden, ratchet 0 (principle
1: one system, the old paths deleted):

  - src/runtime calling the rules (WayRules, GroundWays.plan(), RoomWays' placing functions, the plate search);
  - any GDScript but WayRules calling the rules' entry (WayRules.placed_ways/placed_own) other than the bake's step and the dispatcher
    RoomLayout.placed_ways();
  - a second reader of the records file (WayRecords and bake/way_records.py are the two: one per language);
  - Python placing a way: a placement rule's name anywhere under bake/ or tools/ (the mirror that was bake/vertical_ways.py);
  - the old records: the shell header's `ways`, the plates' `openings`, CaveShellFile.way_spot(), RoomGround.opening_spot().

And the records rules (on made-up records): an end's footprint and a way down's opening follow its spot, laid in plan only through the
room's frame (bake/way_records.py RoomFrame, FIX.905).

    python3 -m unittest tests.test_way_records_contract
"""
import json
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import way_records  # noqa: E402

RULES = "bake/ways/way_rules.gd"
DISPATCH = "bake/layout/room_layout.gd"
BAKE_STEP = "bake/steps/bake_ways.gd"


def files(top, ending):
    for base, _dirs, names in os.walk(os.path.join(ROOT, top)):
        if "__pycache__" in base:
            continue
        for name in names:
            if name.endswith(ending):
                path = os.path.join(base, name)
                with open(path, encoding="utf-8") as handle:
                    yield os.path.relpath(path, ROOT).replace(os.sep, "/"), handle.read().splitlines()


def code(lines, comment="#"):
    for number, line in enumerate(lines, 1):
        yield number, line.split(comment, 1)[0]


def hits(top, ending, pattern, skip=()):
    found = []
    for rel, lines in files(top, ending):
        if rel in skip:
            continue
        for number, text in code(lines):
            if pattern.search(text):
                found.append("%s:%d" % (rel, number))
    return found


class OnePlacer(unittest.TestCase):
    def test_the_runtime_never_runs_the_rules(self):
        rules = re.compile(r"\bWayRules\.|\bGroundWays\.plan\(|\bRoomWays\.(place_against|place_in_corner|place_in_slot|linked|well_places)\(|"
                           r"\bnearest_opening\b|\bhole_on_plate\b")
        self.assertEqual(hits("src/runtime", ".gd", rules), [])

    def test_only_the_bake_step_and_the_dispatcher_enter_the_rules(self):
        entry = re.compile(r"\bWayRules\.(placed_ways|placed_own)\(")
        found = hits("src", ".gd", entry, (RULES, DISPATCH)) + hits("bake", ".gd", entry, (BAKE_STEP, DISPATCH, RULES)) + hits("tools", ".gd", entry)
        self.assertEqual(found, [])

    def test_one_reader_of_the_records_file_a_language(self):
        name = re.compile(r"[\"']ways\.json\.gz[\"']")
        found = (hits("src", ".gd", name, ("src/shared/map/way_records.gd",)) + hits("bake", ".py", name, ("bake/way_records.py", "bake/manifest.py", "bake/stale.py", "bake/godot_variant.py"))
                 + hits("tools", ".py", name))
        self.assertEqual(found, [], "WayRecords and bake/way_records.py read the records (by NAME, path_in())")

    def test_python_places_no_way(self):
        mirror = re.compile(r"(?<!WayRules\.)\b(shell_anchor|rules_spot|rules_anchor|placed_by_rules|place_in_corner|place_against|place_in_slot|inside_stand|"
                            r"shorter_walk|turned_toward|nearest_opening|fit_on_plate|hole_on_plate|hole_of|opening_local|to_room|stacked_over)\b")
        self.assertEqual(hits("bake", ".py", mirror) + hits("tools", ".py", mirror), [])

    def test_one_margin_each_and_no_python_copy_of_the_opening(self):
        """F6 (the one-writer audit, 2026-12-02): a way's opening has one cut margin (WayShape.opening_margin(), the way-shape table's
        `opening_margin`) and its plate one keep-in margin (PlateRim.HOLE_MARGIN), each defined once; Python reads the record's shapes
        and copies no opening check or margin."""
        cut = re.compile(r"\b(HOLE_MARGIN|OPENING_MARGIN|HOLE_GROW|HOLE_REACH)\s*(:\s*float\s*)?=")
        self.assertEqual(sorted(hits("src", ".gd", cut)), ["src/shared/map/height/plate_rim.gd:%d" % n for n in self.lines("src/shared/map/height/plate_rim.gd", cut)])
        self.assertEqual(len(hits("src", ".gd", cut)), 1)
        with open(os.path.join(ROOT, "data/props/way_shapes.json"), encoding="utf-8") as handle:
            self.assertIn("opening_margin", json.load(handle)["numbers"])
        python = re.compile(r"\bdef (opening_on|radius_toward|plate_from|nearest_opening|fit_on_plate)\b|\b(HOLE_MARGIN|HOLE_GROW|HOLE_REACH|OPENING_R)\s*=")
        self.assertEqual(hits("bake", ".py", python) + hits("tools", ".py", python), [])

    @staticmethod
    def lines(rel, pattern):
        with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
            return [n for n, text in code(handle.read().splitlines()) if pattern.search(text)]

    def test_the_old_records_are_gone(self):
        old = re.compile(r"RoomGround\.(opening_spot|opening_of)\(|\.way_hidden\(|\.way_spot\(id|func (opening_spot|way_hidden)\(|"
                         r"CaveShellFile\.of\([^)]*\)\.way_spot\(")
        self.assertEqual(hits("src", ".gd", old), [])
        self.assertFalse(os.path.exists(os.path.join(ROOT, "bake", "vertical_ways.py")))


class Records(unittest.TestCase):
    def test_footprint_and_opening_follow_the_spot(self):
        """The shapes are the game's (WayRecords.encode(): offsets from the spot); a stage that moves the way moves them, never turns them.
        Read in a one-cell room's frame at the plan's origin (RoomFrame: plan = record)."""
        end = {"at": [1.0, 2.0], "facing": 90.0, "size": [1.8, 5.0], "way": "stairs", "placed_by": "default",
               "footprint_off": [-2.5, -0.9, 2.5, 0.9], "opening_off": [-2.2, -0.9, 2.5, 0.9]}
        cell = way_records.RoomFrame((0.0, 0.0))
        self.assertEqual([round(v, 2) for v in way_records.piece_box("down", way_records.anchor_of(end), cell)], [-1.5, 1.1, 3.5, 2.9])
        end["at"] = [3.0, 2.0]
        a = way_records.anchor_of(end)
        self.assertEqual([round(v, 2) for v in way_records.piece_box("down", a, cell)], [0.5, 1.1, 5.5, 2.9])
        self.assertEqual([round(v, 2) for v in way_records.hole_box(a, cell)], [0.8, 1.1, 5.5, 2.9])

    def test_a_way_over_the_ground_or_an_arrow_has_no_opening_of_its_own(self):
        end = {"at": [0.0, 0.0], "facing": 0.0, "size": [2.0, 2.0], "way": "steps", "placed_by": "ground", "ground": True}   # encode() gives it no shape
        a = way_records.anchor_of(end)
        self.assertIsNone(way_records.hole_box(a, way_records.RoomFrame((0.0, 0.0))))
        self.assertIsNone(way_records.piece_box("down", a, way_records.RoomFrame((0.0, 0.0))))

    def test_a_way_shape_is_laid_in_plan_only_through_the_room_frame(self):
        """FIX.905: a record's spot is in its room's own frame, stretched over the room's rectangle, its shape at the room's scale; the
        Python readers lay a shape in plan only through bake/way_records.py (RoomFrame, placed()). No other module reads the shape's
        offsets (the old `cx + x0` reading, unstretched, cut 104839's opening 4.1 off its rope)."""
        keys = re.compile(r"[\"'](footprint_off|opening_off|arrow_off)[\"']")
        skip = ("bake/way_records.py",)
        self.assertEqual(hits("bake", ".py", keys, skip) + hits("tools", ".py", keys, skip), [])


if __name__ == "__main__":
    unittest.main()
