"""FIX.795 (steps 1 and 2): every way up or down is placed ONCE, by the rules (the ways step, bake/ways/land_ways.py), into the way records
(data/world/ways.json.gz); the game and the bake's Python stages read them (WayRecords, bake/ways/way_records.py). Forbidden, ratchet 0 (principle
1: one system, the old paths deleted):

  - src/runtime calling the rules (WayRules, GroundWays.plan(), RoomWays' placing functions, the plate search);
  - any GDScript but WayRules calling the rules' entry (WayRules.placed_ways/placed_own) other than the dispatcher RoomLayout.placed_ways();
  - a second reader of the records file (WayRecords and bake/ways/way_records.py are the two: one per language);
  - Python placing a way: a placement rule's name anywhere under bake/ or tools/ (the mirror that was bake/vertical_ways.py);
  - the old records: the shell header's `ways`, the plates' `openings`, TileStore.way_spot(), RoomGround.opening_spot().

And the records rules (on made-up records): an end's footprint and a way down's opening follow its spot, laid in plan only through the
room's frame (bake/ways/way_records.py RoomFrame, FIX.905).

    python3 -m unittest tests.test_way_records_contract
"""
import json
import os
import re
import sys
import unittest
from typing import ClassVar

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.verification import way_rules  # noqa: E402
from bake.ways import way_encode, way_records  # noqa: E402

RULES = "tools/found_gd/ways/way_rules.gd"
DISPATCH = "tools/found_gd/layout/room_layout.gd"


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
        found = hits("src", ".gd", entry, (RULES, DISPATCH)) + hits("bake", ".gd", entry) + hits("tools", ".gd", entry, (DISPATCH, RULES))
        self.assertEqual(found, [])

    def test_one_reader_of_the_records_file_a_language(self):
        name = re.compile(r"[\"']ways\.json\.gz[\"']")
        found = (hits("src", ".gd", name, ("src/shared/map/way_records.gd", "src/shared/map/bake_folder.gd")) + hits("bake", ".py", name, ("bake/ways/way_records.py", "bake/shared/manifest.py", "bake/shared/godot_variant.py"))
                 + hits("tools", ".py", name))
        self.assertEqual(found, [], "BakeFolder names the file once; WayRecords and bake/ways/way_records.py read the records (by NAME, path_in())")

    def test_the_records_are_refused_and_put_in_python_only(self):
        gone = re.compile(r"\b(refused_ends|unfitted|unfit_ceiling|way_plate_ratchet)\b|\.ways\.json\.gz")
        self.assertEqual(hits("bake", ".gd", gone) + hits("tools", ".gd", gone) + hits("src", ".gd", gone), [])
        handed = re.compile(r"\.ways\.json\.gz|--ways=|\b6m\b")
        self.assertEqual(hits("bake", ".sh", handed) + hits("bake", ".py", re.compile(r"\.ways\.json\.gz|add_argument\(\"--ways\""), ("bake/tools/room_facts_fixture.py",)), [])

    def test_the_fixtures_ways_are_the_python_steps(self):
        step = re.compile(r"\bfunc (file_of|write_gzip|_sides|records)\(|\bPROSE\b|\bWayHeights\.(of_records|put)\(|\bfunc (of_records|put|anchor_of)\(")
        self.assertEqual([hit for hit in hits("tools", ".gd", step) if hit.startswith("tools/found_gd/ways/way_heights.gd:")], [])
        called = re.compile(r"bake_ways\.gd\"\)|\bBAKE_WAYS\b|\bWayHeights\.(of_records|put)\(")
        self.assertEqual(hits("bake", ".gd", called) + hits("tools", ".gd", called) + hits("src", ".gd", called) + hits("tests", ".gd", called), [])
        given = re.compile(r"\bdef (base|taken)\(given|\bdef finish_ways\b|\bdef shell_input\(given")
        self.assertEqual(hits("bake", ".py", given) + hits("tools", ".py", given), [])

    def test_the_python_placement_lives_in_the_ways_step(self):
        mirror = re.compile(r"(?<!WayRules\.)\b(shell_anchor|rules_spot|rules_anchor|placed_by_rules|place_in_corner|place_against|place_in_slot|inside_stand|"
                            r"shorter_walk|turned_toward|nearest_opening|fit_on_plate|hole_on_plate|hole_of|opening_local|to_room|stacked_over|crossed_rooms|"
                            r"shell_placed|moved_against|stand_free|placed_own|one_drawer|drawer_rank|column_under)\b")
        found = hits("bake", ".py", mirror) + hits("tools", ".py", mirror)
        self.assertEqual([hit for hit in found if not hit.startswith("bake/ways/")], [])
        owners = {"place_in_corner": "bake/ways/room_slots.py", "place_against": "bake/ways/room_slots.py", "place_in_slot": "bake/ways/room_slots.py",
                  "nearest_opening": "bake/ways/plate_fit.py", "fit_on_plate": "bake/ways/plate_fit.py",
                  "inside_stand": "bake/ways/inside_stand.py", "shorter_walk": "bake/ways/inside_stand.py", "crossed_rooms": "bake/ways/room_clear.py",
                  "clear_of_rooms": "bake/ways/room_clear.py", "shell_placed": "bake/ways/shell_ways.py", "moved_against": "bake/ways/way_lean.py",
                  "stand_free": "bake/ways/way_lean.py", "wall_depths": "bake/ways/wall_depths.py", "placed_own": "bake/ways/placed_ways.py",
                  "one_drawer": "bake/ways/placed_ways.py", "drawer_rank": "bake/ways/placed_ways.py", "column_under": "bake/ways/way_columns.py",
                  "lean": "bake/ways/way_lean.py", "lanes_up": "bake/ways/ledge_course.py", "leg_walks": "bake/ways/ledge_course.py",
                  "zigzag": "bake/ways/ledge_course.py", "land_stages": "bake/ways/ground_between.py",
                  "model_ends": "bake/ways/ground_ends.py", "deck_ladder": "bake/ways/deck_ends.py",
                  "beside_ends": "bake/ways/deck_ends.py", "bank_side": "bake/ways/deck_ends.py", "deck_mode": "bake/ways/deck_ends.py",
                  "passage_open": "bake/ways/ground_passage.py", "passage_landing": "bake/ways/ground_passage.py",
                  "anchor_for": "bake/ways/ground_anchor.py", "ground_support": "bake/ways/ground_anchor.py",
                  "ground_route": "bake/ways/ground_anchor.py", "climb_at_side": "bake/ways/ground_placed.py",
                  "pair_words": "bake/ways/ground_placed.py", "fall_aside": "bake/ways/ground_placed.py"}
        for name, owner in owners.items():
            defined = hits("bake", ".py", re.compile(r"\bdef %s\b" % name))
            self.assertEqual([hit.split(":")[0] for hit in defined], [owner], name)

    def test_one_margin_each_and_one_python_owner_of_the_opening(self):
        cut = re.compile(r"\b(HOLE_MARGIN|OPENING_MARGIN|HOLE_GROW|HOLE_REACH)\s*(:\s*float\s*)?=")
        self.assertEqual(sorted(hits("src", ".gd", cut)), ["src/shared/map/height/plate_rim.gd:%d" % n for n in self.lines("src/shared/map/height/plate_rim.gd", cut)])
        self.assertEqual(len(hits("src", ".gd", cut)), 1)
        python = re.compile(r"\bdef (opening_on|radius_toward|plate_from)\b|\b(HOLE_MARGIN|HOLE_GROW|HOLE_REACH|OPENING_R)\s*=")
        owner = os.path.join("bake", "shared", "plate_rim.py")
        self.assertEqual([hit for hit in hits("bake", ".py", python) + hits("tools", ".py", python) if not hit.startswith(owner + ":")], [])

    @staticmethod
    def lines(rel, pattern):
        with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
            return [n for n, text in code(handle.read().splitlines()) if pattern.search(text)]

    def test_the_old_records_are_gone(self):
        old = re.compile(r"RoomGround\.(opening_spot|opening_of)\(|\.way_hidden\(|\.way_spot\(id|func (opening_spot|way_hidden)\(|"
                         r"TileStore\.of\([^)]*\)\.way_spot\(")
        self.assertEqual(hits("src", ".gd", old), [])
        self.assertFalse(os.path.exists(os.path.join(ROOT, "bake", "vertical_ways.py")))

    def test_no_way_door_hangs_in_a_doorway(self):
        old = re.compile(r"WayDoor_|\b(hang_way_door|hang_way_leaf|arch_leaf_of_lid)\b")
        found = hits("src", ".gd", old) + hits("tests", ".gd", old)
        self.assertEqual(found, [])

    def test_only_the_bake_decides_a_course_whole(self):
        whole = re.compile(r"\bGroundLedges\.(against_face|ledge_whole|leg_walks|planned)\(")
        found = hits("src", ".gd", whole) + hits("bake", ".gd", whole) \
            + hits("tools", ".gd", whole, ("tools/found_gd/ground/ground_ways.gd",))
        self.assertEqual(found, [])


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
        end = {"at": [0.0, 0.0], "facing": 0.0, "size": [2.0, 2.0], "way": "steps", "placed_by": "ground", "ground": True}
        a = way_records.anchor_of(end)
        self.assertIsNone(way_records.hole_box(a, way_records.RoomFrame((0.0, 0.0))))
        self.assertIsNone(way_records.piece_box("down", a, way_records.RoomFrame((0.0, 0.0))))

    def test_shell_spots_includes_arrow_down_with_opening(self):
        doc = {"ends": {"1": {
            "down": {"at": [0.0, 0.0], "facing": 180.0, "size": [1.8, 3.4], "way": "stairs", "arrow": True, "ground": False,
                     "opening_off": [-1.2, -1.7, 1.2, 2.0], "arrow_off": [0.0, -1.95]},
            "up": {"at": [0.0, 0.0], "facing": 0.0, "size": [1.4, 1.3], "way": "ladder", "arrow": True, "ground": False},
        }}}
        spots = way_records.shell_spots(doc, ["1"], set())
        self.assertIn(("1", "down"), spots)
        self.assertNotIn(("1", "up"), spots)

    def test_a_way_shape_is_laid_in_plan_only_through_the_room_frame(self):
        """FIX.905: a record's spot is in its room's own frame, stretched over the room's rectangle, its shape at the room's scale; the
        Python readers lay a shape in plan only through bake/ways/way_records.py (RoomFrame, placed()). No other module reads the shape's
        offsets (the old `cx + x0` reading, unstretched, cut 104839's opening 4.1 off its rope)."""
        keys = re.compile(r"[\"'](footprint_off|opening_off|arrow_off)[\"']")
        skip = ("bake/ways/way_records.py", "bake/ways/way_encode.py")
        self.assertEqual(hits("bake", ".py", keys, skip) + hits("tools", ".py", keys, skip), [])

    def seat(self, ends, seated, heights=None):
        import gzip
        import tempfile

        from bake.edge_land import side_way_pieces
        from bake.shared.store import Store
        from bake.ways import seat_pieces, way_export, way_pieces
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        seated_path = os.path.join(folder.name, "seated.json.gz")
        with gzip.open(seated_path, "wt", encoding="utf-8") as handle:
            json.dump({"schema": way_records.SCHEMA, "ends": seated, "heights": heights or {}}, handle)
        store = Store(os.path.join(folder.name, "pieces.sqlite"))
        self.addCleanup(store.close)
        with store.tx() as tx:
            way_pieces.put(tx, json.loads(json.dumps(ends)))
            side_way_pieces.put(tx, {"a|b": {"drawer": "kit"}})
            tx.set_step(way_pieces.BY, "ran")
        given = way_records.read(seated_path)
        shell = way_records.taken(store, "shell")
        with store.tx() as tx:
            count = len(seat_pieces.put(tx, shell["ends"], seat_pieces.Seated(given["ends"], given["heights"], set(), {})))
        out = way_export.export(store, way_records.path_in(os.path.join(folder.name, "world")), say=lambda _m: None)
        return way_records.read(out), count, out

    def test_the_ground_ends_seated_on_the_final_land_replace_only_theirs(self):
        cave = {"at": [1.0, 1.0], "way": "hole", "ground": False, "plate_fit": "moved"}
        ends = {"1": {"up": {"at": [0.0, 0.0], "way": "ladder", "ground": True, "stage": "first land"}, "down": cave},
                "2": {"down": {"at": [0.5, 0.5], "way": "ladder", "ground": True}}}
        seated = {"1": {"up": {"at": [0.0, 0.0], "way": "ledge", "ground": True}}, "2": {"down": {"at": [0.5, 0.5], "way": "ladder", "ground": True}}}
        doc, count, out = self.seat(ends, seated)
        self.assertEqual(count, 2)
        self.assertEqual(doc["ends"]["1"]["up"], seated["1"]["up"])
        self.assertEqual(doc["ends"]["1"]["down"], cave)
        self.assertEqual(doc["sides"], {"rows": {"a|b": {"drawer": "kit"}}, "schema": way_records.SCHEMA})
        from bake.shared import godot_variant
        self.assertTrue(godot_variant.twin_holds(out))

    def test_every_drawn_end_takes_its_height_from_the_final_land(self):
        stale = {"at": [1.0, 1.0], "way": "hole", "ground": False, "floor_rise": -0.5, "reach": 4.6, "reach_by": "storey", "foot_by": "land"}
        kept = {"at": [2.0, 2.0], "way": "ladder", "ground": False, "floor_rise": 0.2}
        heights = {"1": {"down": {"reach": 5.12, "reach_by": "pair", "foot_by": "plane"}}}
        doc, _count, _out = self.seat({"1": {"down": stale}, "2": {"up": kept}}, {}, heights)
        self.assertEqual(doc["ends"]["1"]["down"], {"at": [1.0, 1.0], "way": "hole", "ground": False, "reach": 5.12, "reach_by": "pair",
                                                    "foot_by": "plane"})
        self.assertEqual(doc["ends"]["2"]["up"], kept)

    def test_a_height_for_an_end_that_is_not_there_is_an_error(self):
        with self.assertRaises(ValueError):
            self.seat({"1": {"up": {"at": [0.0, 0.0], "way": "ladder", "ground": False}}}, {}, {"1": {"down": {"reach": 4.0}}})

    def test_a_way_over_the_ground_on_one_land_only_is_an_error(self):
        with self.assertRaises(ValueError):
            self.seat({"1": {"up": {"at": [0.0, 0.0], "way": "ladder", "ground": True}}},
                      {"1": {"up": {"at": [0.0, 0.0], "way": "hole", "ground": False}}})

    def test_missing_way_pieces_do_not_fall_back_to_data_world(self):
        import contextlib
        import io
        import tempfile

        from bake.shared.store import Store
        from bake.ways import way_export
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        store_path = os.path.join(folder.name, "empty.sqlite")
        store = Store(store_path)
        self.addCleanup(store.close)
        with self.assertRaises(way_records.NoWayBake):
            way_records.base(store.reader())
        with self.assertRaises(way_records.NoWayBake):
            way_records.taken(store)
        self.assertFalse(hasattr(way_records, "last_world"))
        out_dir = os.path.join(folder.name, "out")
        with contextlib.redirect_stdout(io.StringIO()), self.assertRaises(way_records.NoWayBake):
            way_export.main(["export", "--out=" + out_dir, "--store=" + store_path])
        self.assertFalse(os.path.exists(way_records.path_in(out_dir)))

    def test_way_export_cli_writes_into_out_folder(self):
        import contextlib
        import io
        import tempfile

        from bake.inputs import hand_receipts
        from bake.layout import baked_layout
        from bake.shared import godot_variant, world_io
        from bake.shared.store import Store
        from bake.ways import frame_receipts, way_export, way_pieces, way_receipts
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        store_path = os.path.join(folder.name, "pieces.sqlite")
        store = Store(store_path)
        self.addCleanup(store.close)
        with store.tx() as tx:
            way_pieces.put(tx, {"1": {"up": {"at": [0.0, 0.0], "way": "ladder", "ground": False}}})
            tx.set_step(way_pieces.BY, "ran")
            tx.put(way_receipts.SEAT_FIELD, way_receipts.PATHS, {}, "test")
            tx.put(way_receipts.SEAT_FIELD, frame_receipts.LAND, {"#": "o", "c": "LandState", "id": 1, "v": {
                "elevation": {"#": baked_layout.MARK, "of": baked_layout.ROOM, "path": "layout/land/elevation"}, "hand_stands": {}}}, "test")
        hand_receipts.put_book(store, hand_receipts.new_book(), hand_receipts.SIDES)
        world_io.put_files(store, {world_io.SURFACE: b"{}"}, "world")
        out_dir = os.path.join(folder.name, "out")
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(way_export.main(["export", "--out=" + out_dir, "--store=" + store_path]), 0)
        written = way_records.path_in(out_dir)
        self.assertTrue(os.path.isfile(written))
        self.assertTrue(godot_variant.twin_holds(written))
        self.assertTrue(os.path.isfile(os.path.join(out_dir, hand_receipts.FILE)))


class ShippedRecords(unittest.TestCase):
    """The rules the verify's check `way_records` (step 8y, bake/verification/way_rules.py) holds the shipped records to, on made-up records;
    the ways' spots, columns and supports are tests/test_way_arrive.py's, test_way_columns.py's and test_way_supports.py's."""
    RECTS: ClassVar = {"1": [-0.5, -0.5, 1.0, 1.0, 1.0], "2": [0.5, -0.5, 1.0, 1.0, 1.0]}

    @staticmethod
    def said(**words):
        return {"args": [word for key, value in words.items() for word in ("s:" + key, "s:" + value)]}

    def test_every_exit_up_or_down_has_its_record(self):
        exits = {"1": [("up", ["2"], []), ("east", ["2"], []), ("down", [], ["NO_EXIT"])], "2": [("down", ["1"], [])]}
        ends = {"1": {"up": {"far": "2"}}, "2": {"down": {"far": "1"}}}
        self.assertEqual(way_rules.record_faults(ends, exits), [])
        self.assertEqual(way_rules.no_exit(ends, exits), [])
        self.assertEqual(way_rules.record_faults({"1": ends["1"]}, exits), ["2 down: no record"])
        self.assertEqual(way_rules.record_faults(dict(ends, **{"2": {"down": {"far": "3"}}}), exits), ["2 down: leads to 3, the map to 1"])
        ends["1"]["down"] = {"far": "", "way": "hole"}
        self.assertEqual(way_rules.no_exit(ends, exits), ["1 down (hole)"])

    def test_a_ways_kind_is_its_edges(self):
        edge = {"a": "1", "b": "2", "dir_a": "up", "dir_b": "down", "exit_a": True, "exit_b": True, "way": {"kind": "stairs"}}
        ends = {"1": {"up": {"way": "stairs"}}, "2": {"down": {"way": "trapdoor", "place": self.said(way_said="stairs")}}}
        self.assertEqual(way_rules.kind_faults([edge], ends), [])
        ends["2"]["down"]["place"] = self.said(way_said="trapdoor", way_kind="stairs")
        self.assertEqual(way_rules.kind_faults([edge], ends), [], "a pair whose kind the ground way took from the other end")
        ends["2"]["down"]["place"] = self.said(way_said="trapdoor")
        self.assertEqual(way_rules.kind_faults([edge], ends), ["2 down: the edge a stairs, the record a trapdoor"])
        ends["1"]["up"]["way"] = "slope"
        self.assertEqual(way_rules.kind_faults([edge], ends), ["1 up: the edge a stairs, the record a slope", "2 down: the edge a stairs, the record a trapdoor"])

    def ground(self, surfaces=None, **change):
        way = dict({"a": (0.0, 1.0, -7.0), "b": (16.0, 4.0, -7.0), "lo": "1", "hi": "2", "rise": 3.0, "land": True}, **change)
        ends = {"1": {"up": {"at": [0.0, 7.0, 0.0], "far": "2", "ground": True, "place": way_encode.gd_native({"ground_way": way})}}}
        return way_rules.ground_faults(ends, self.RECTS, lambda points: np.where(points[:, 0] < 8.0, 1.0, 4.0), surfaces)

    def test_a_way_over_the_ground_runs_between_its_two_rooms_on_the_land(self):
        self.assertEqual(self.ground(), [])
        self.assertEqual(self.ground(hi="3"), ["1 up: a way between 1 and 3, not to 2"])
        self.assertEqual(self.ground(rise=5.0), ["1 up: rises 5.00, its ends 3.00"])
        self.assertEqual(self.ground(a=(0.0, 1.5, -7.0), rise=2.5), ["1 up: ends at 1.50, the land at 1.00"])
        self.assertEqual(self.ground(a=(0.0, 1.5, -7.0), rise=2.5, land=False), [], "a way off the land stands on its rooms' floors")
        self.assertEqual(self.ground(a=(0.0, 1.0, -8.5)), ["1 up: stands at [0.0, 7.0], its way ends at [0.0, 8.5]", "1 up: ends 0.50 past its room's line"])

    def test_a_stretched_rooms_end_stands_where_its_way_ends(self):
        way = {"a": (4.0, 1.0, -8.0), "b": (40.0, 4.0, -8.0), "lo": "1", "hi": "2", "rise": 3.0, "land": True}
        rects = {"1": [-1.0, -2.0, 2.0, 4.0, 1.0], "2": [2.5, -0.5, 1.0, 1.0, 1.0]}
        spot = way_records.RoomFrame((0.0, 0.0), (2.0, 4.0)).from_plan((4.0, 8.0))
        end = {"at": [*spot, 0.0], "far": "2", "ground": True, "place": way_encode.gd_native({"ground_way": way})}
        land = lambda points: np.where(points[:, 0] < 8.0, 1.0, 4.0)  # noqa: E731
        self.assertEqual(way_rules.ground_faults({"1": {"up": end}}, rects, land), [])
        unscaled = dict(end, at=[4.0, 8.0, 0.0])
        self.assertEqual(len(way_rules.ground_faults({"1": {"up": unscaled}}, rects, land)), 1)

    def test_an_arrow_the_shell_set_stands_on_the_point_it_was_set_on(self):
        for dims, scale in (((1.0, 1.0), 1.0), ((2.0, 1.0), 1.0), ((3.0, 2.0), 0.5)):
            frame = way_records.RoomFrame((16.0, 32.0), dims, scale)
            anchor = {"at": [1.0, -2.0]}
            way_records.set_arrow(anchor, frame, (21.0, 27.0))
            spot = way_records.arrow_spot(anchor, frame)
            self.assertAlmostEqual(spot[0], 21.0, delta=0.05, msg=str((dims, scale)))
            self.assertAlmostEqual(spot[1], 27.0, delta=0.05, msg=str((dims, scale)))

    def test_a_way_between_two_waters_ends_on_the_water_over_the_bed(self):
        two = {"1": (1, 1.5), "2": (2, 4.0)}
        on_water = {"a": (0.0, 1.5, -7.0), "rise": 2.5}
        self.assertEqual(self.ground(two, **on_water), [])
        self.assertEqual(self.ground(two), ["1 up: ends at 1.00, the water at 1.50"], "an end on the bed under the water")
        self.assertEqual(self.ground(two, a=(0.0, 1.7, -7.0), rise=2.3), ["1 up: ends at 1.70, the water at 1.50"])
        for other in ({"1": (1, 1.5), "2": (1, 4.0)}, {"1": (1, 1.5), "2": (2, 2.0)}, {"1": (1, 1.5)}):
            self.assertEqual(self.ground(other, **on_water), ["1 up: ends at 1.50, the land at 1.00"], "one water, a small step or a dry room: the land")
        self.assertEqual(self.ground({"1": (1, 0.5), "2": (2, 4.0)}), [], "ground over the water is the end")

    def test_a_lid_lies_at_the_lowest_land_of_its_opening(self):
        end = {"at": [0.0, 0.0], "facing": 0.0, "size": [2.0, 2.0], "way": "hole", "foot_by": "land", "floor_rise": 0.5,
               "place": way_encode.gd_native({"at": [0.0, 0.0], "facing": 0.0, "size": [2.0, 2.0], "way": "hole"})}
        lids = lambda land, floor: way_rules.lid_faults({"1": {"down": end}}, {"1": floor}, self.RECTS, lambda points: np.full(len(points), land), {"1"})  # noqa: E731
        self.assertEqual(lids(10.5, 10.0), [])
        self.assertEqual(lids(12.0, 10.0), ["1 down: its hole's lid at 10.50, the land at 12.00"])

    def test_a_way_ups_foot_stands_on_the_lowest_land_under_it(self):
        for way, by in (("stairs", "plane"), ("slope", "plane"), ("ladder", "land")):
            place = {"at": [0.0, 0.0], "facing": 0.0, "size": [2.0, 2.0], "way": way}
            end = dict(place, foot_by=by, floor_rise=0.0, place=way_encode.gd_native(place))
            feet = lambda land, end=end: way_rules.lid_faults({"1": {"up": end}}, {"1": 10.0}, self.RECTS, lambda points: np.full(len(points), land), {"1"})  # noqa: E731
            self.assertEqual(feet(10.0), [])
            self.assertEqual(feet(8.0), ["1 up: its %s's foot at 10.00, the land at 8.00" % way])

    def test_a_lid_may_differ_from_the_land_by_half_a_step_of_the_lands_half_floats(self):
        end = {"at": [0.0, 0.0], "facing": 0.0, "size": [2.0, 2.0], "way": "hole", "foot_by": "land", "floor_rise": 0.5,
               "place": way_encode.gd_native({"at": [0.0, 0.0], "facing": 0.0, "size": [2.0, 2.0], "way": "hole"})}
        lids = lambda land, floor: way_rules.lid_faults({"1": {"down": end}}, {"1": floor}, self.RECTS, lambda points: np.full(len(points), land), {"1"})  # noqa: E731
        self.assertEqual(lids(133.6, 133.13), [])
        self.assertEqual(len(lids(133.6, 133.0)), 1)
        self.assertEqual(lids(10.52, 10.0), [])
        self.assertEqual(len(lids(10.6, 10.0)), 1)

    def test_an_indoor_room_with_a_way_down_is_judged_by_its_own_relief_not_the_land(self):
        end = {"at": [0.0, 0.0], "facing": 0.0, "size": [2.0, 2.0], "way": "stairs", "foot_by": "land", "floor_rise": 0.5,
               "place": way_encode.gd_native({"at": [0.0, 0.0], "facing": 0.0, "size": [2.0, 2.0], "way": "stairs"})}
        lids = lambda surfaced: way_rules.lid_faults({"1": {"down": end}}, {"1": 10.0}, self.RECTS, lambda points: np.full(len(points), 30.0), surfaced)  # noqa: E731
        self.assertEqual(len(lids({"1"})), 1)
        self.assertEqual(lids(set()), [])


if __name__ == "__main__":
    unittest.main()
