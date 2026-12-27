"""What step 5h hands on to step 5 (bake/land/heights_pieces.py): the made-up map of the rehearsal reaches no stacked room and no gem, so the rooms, the story and the
grids here hold them. What is taken back is what was put, in the order the world's files are written in; a part asked for and not handed on stops with its
name; an edited room moves its own piece and no other; what the pieces hold is the same from another folder and at another time. What wakes the step: tests/test_heights_wakes.py.

    python3 -m unittest tests.test_heights_step"""
import gzip
import json
import os
import sys
import tempfile
import types
import unittest
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from bake import recipe  # noqa: E402
from bake.inputs import hand_receipts  # noqa: E402
from bake.land import heights_pieces as pieces  # noqa: E402
from bake.land import heights_step, landform_field  # noqa: E402
from bake.land.held import NotHeld  # noqa: E402
from bake.land.story import floor_shifts, stamped_floors  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared.store import Store  # noqa: E402

BOX = {"west": -130, "east": 140, "south": -3, "north": 129, "ground_texels_per_room": 3}
TEXELS = 2
ROWS, WIDTH = 133 * TEXELS, 271 * TEXELS
BED = "900000000001"


def rooms():
    return {i: {"x": x, "y": 5, "z": z, "exits": []} for i, x, z in (("20", 1, 0), ("3", 2, 0), ("21", 1, 1), ("22", 1, 2), ("40", 9, 0), ("7", -100, 0))}


def story():
    return {"storeys": {"22": 2, "21": 1}, "needs": {("20", "21"): {"need": 4.5, "origin": "word", "words": ["a ladder"], "rule": "steep"}, ("21", "22"): {"need": 3.0}},
            "statements": [{"id": "HS.2", "kind": "above", "rooms": ["21", "20"]}, {"id": "HS.1", "kind": "level", "rooms": ["3", "20"]}],
            "statement_edges": [("20", "21", 3.0, "HS.2"), ("20", "21", 1.0, "HS.2")], "unions": [["3", "20"]], "links": [["20", "21", "up"]],
            "enforced": [{"upper": "21", "lower": "20", "z": 1, "a": 2}], "cycle": {("3", "20"), ("20", "21")}, "guarantees": [["fall", "20", "3", 2.0]],
            "elevation_outcomes": [], "dry_lines": [["readings_water.json", "mume:3", "bed", "3"], ["readings_water.json", "mume:9", "land", None]],
            "unpaired": ["40"], "dropped": [], "squeezed": [], "occupied": [], "water_falls": [{"room": "3", "why": "test"}],
            "clues": 4, "stacked_links": 2, "elevation_zero": 0.25, "world": {"20", "3", "40", "7"}, "solved": {"20": 1.5, "3": 1.0, "21": 5.5, "22": 8.5},
            "held_why": {"3": "anchor"}, "cluster_of": {"20": 9, "21": 9, "3": 4}}


def a_pass(objects, **changes):
    rng = np.random.default_rng(4)
    for name in pieces.OBJECT_FILES:
        with open(os.path.join(objects, name), "wb") as handle:
            handle.write(name.encode())
    per_room = BOX["ground_texels_per_room"]
    made = dict(
        rooms=rooms(), height={"3": 1.0, "20": 1.1, "7": -0.3, "40": 2.0}, box=BOX, texels=TEXELS, rows=ROWS, width=WIDTH, per_room=per_room, story=story(),
        solve={"flows": [("3", "20"), ("20", "40")], "beds": {BED: {"height": 3.25, "of": "20"}}, "house_rooms": {"40"}, "landform": {"7": {"rel": 2, "form": "crown"}},
               "silent": {"21": True}, "areas": "asked by nobody"},
        layer={"absent": {"7"}}, height_report={"steps": {"over": 1, "b": 2, "a": 3}, "corridor_cells": 5}, fit_report={"coast": {"carved": [1, 2]}},
        hand_courses=[{"id": "z", "points": [(1.0, 2.5), (3.0, 4.0)], "width": 0.5}, {"id": "a", "points": [(0.0, 0.0)]}],
        surface=rng.integers(-900, 900, ROWS * WIDTH).astype(np.float16).astype(np.float64).tolist(), rooms_height={5: 0.1, 2: 7.25, ROWS * WIDTH - 1: 1.0 / 3.0},
        classes=rng.integers(0, 255, (133 * per_room, 271 * per_room, 4)).astype(np.uint8), far_blue=rng.integers(0, 255, (133 * per_room, 271 * per_room)).astype(np.uint8))
    made.update(changes)
    return types.SimpleNamespace(**made)


class HandedOn(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder = folder.name
        self.store = Store(os.path.join(self.folder, "pieces.sqlite"))
        self.addCleanup(self.store.close)

    def objects(self, name="objects"):
        path = os.path.join(self.folder, name)
        os.makedirs(path, exist_ok=True)
        return path

    def made(self, folder="objects", **changes):
        objects = self.objects(folder)
        return pieces.pieces_of(a_pass(objects, **changes), objects)

    def taken(self, **changes):
        pieces.put(self.store, self.made(**changes))
        return pieces.take(self.store.reader(), rooms(), BOX, TEXELS)

    def test_what_is_taken_is_what_was_put(self):
        want, got = a_pass(self.objects()), self.taken()
        self.assertEqual((got.height, list(got.height)), (want.height, [i for i in rooms() if i in want.height]))
        self.assertEqual((got.house_rooms, got.absent), ({"40"}, {"7"}))
        self.assertEqual(json.dumps(got.report), json.dumps(want.height_report))
        self.assertEqual((got.coast_carved, got.hand_courses), ([1, 2], want.hand_courses))
        self.assertEqual(got.surface, want.surface)
        self.assertEqual(got.rooms_height, want.rooms_height)
        self.assertEqual(got.classes.tobytes(), want.classes.tobytes())
        self.assertEqual(got.far_rivers.tobytes(), want.far_blue.tobytes())
        for name in ("flows", "beds", "house_rooms", "landform"):
            self.assertEqual(got.solve[name], want.solve[name], name)
        self.assertEqual(got.solve["silent"], {"21"})
        self.assertEqual(list(got.solve["landform"]["7"]), ["rel", "form"])

    def test_the_story_of_stacked_rooms_comes_back_whole(self):
        want, got = story(), self.taken().story
        for name in ("storeys", "world", "solved", "held_why", "cycle", "statements", "statement_edges", "unions", "links", "enforced", "guarantees", "unpaired", "dry_lines",
                     "water_falls", "clues", "stacked_links", "elevation_zero"):
            self.assertEqual(got[name], want[name], name)
        self.assertEqual(list(got["storeys"]), ["22", "21"])
        self.assertEqual(json.dumps(got["enforced"]), json.dumps(want["enforced"]))
        self.assertEqual(got["needs"], {("20", "21"): {"need": 4.5, "origin": "word", "words": ["a ladder"]}, ("21", "22"): {"need": 3.0}})
        self.assertEqual(got["cluster_of"], {"20": "20", "21": "20", "3": "3"})
        self.assertNotIn("21", got["world"])

    def test_the_dry_lines_handed_on_are_answered(self):
        book = hand_receipts.new_book()
        hand_receipts.dry_receipts(book, self.taken().story["dry_lines"], {"3": {"terrain": "FIELD", "dry_ground": "bed"}})
        self.assertEqual({row["row"]: row["verdict"] for row in hand_receipts.receipts(book)}, {"mume:3": "taken", "mume:9": "waiting"})

    def test_a_part_that_is_not_handed_on_stops_with_its_name(self):
        got = self.taken()
        for part, name in ((got.solve, "areas"), (got.story, "receipts")):
            for ask in (lambda part=part, name=name: part[name], lambda part=part, name=name: part.get(name)):
                with self.assertRaisesRegex(NotHeld, "step 5h hands on no %s" % name):
                    ask()

    def test_a_piece_that_is_gone_stops_with_its_name(self):
        for kind, key in ((pieces.SURFACE, "0,0"), (pieces.ROOMS_HEIGHT, "-1,1"), (pieces.CLASSES, "1,0"), (pieces.STORY, "storeys/21"), (pieces.STORY, "clues")):
            with self.subTest(kind=kind, key=key):
                pieces.put(self.store, self.made())
                with self.store.tx() as tx:
                    tx.remove(kind, key, pieces.BY)
                with self.assertRaisesRegex(LookupError, "%s %s" % (kind, key)):
                    pieces.take(self.store.reader(), rooms(), BOX, TEXELS)

    def test_a_store_without_the_heights_says_so(self):
        with self.assertRaisesRegex(LookupError, "step 5h"):
            pieces.take(self.store.reader(), rooms(), BOX, TEXELS)

    def test_the_same_values_move_no_piece_and_an_edit_moves_its_own(self):
        pieces.put(self.store, self.made())
        again = pieces.put(self.store, self.made(folder="elsewhere"))
        self.assertEqual((again["changed"], again["removed"]), (0, 0))
        before = self.made()
        height = dict(a_pass(self.objects()).height, **{"20": 1.2})
        after = self.made(height=height)
        moved = {(kind, key) for kind in pieces.KINDS for key in set(before[kind]) | set(after[kind]) if before[kind].get(key) != after[kind].get(key)}
        self.assertEqual(moved, {(pieces.ROOM, "20")})
        pieces.put(self.store, after)
        held = self.store.reader()
        self.assertEqual({kind: held.all_bytes(kind) for kind in pieces.KINDS}, after)

    def test_a_height_the_grids_numbers_cannot_hold_stops_the_step(self):
        surface = a_pass(self.objects()).surface
        surface[3] = 0.1
        with self.assertRaisesRegex(ValueError, pieces.SURFACE):
            self.made(surface=surface)

    def test_a_height_of_a_room_the_map_does_not_hold_stops_the_step(self):
        with self.assertRaisesRegex(ValueError, "999"):
            self.made(height={"999": 1.0})


class TrialShifts(unittest.TestCase):
    """The compiled landform objects lie in the scratch folder, which no recorded read names: the step hands their sums to the story cache itself."""

    def run_step(self, folder, crest):
        ran = []

        def compile_into(_map, objects, _settle, _found):
            with open(os.path.join(objects, landform_field.GROUPS), "w", encoding="utf-8") as handle:
                json.dump({"crest": crest}, handle)
            with gzip.open(os.path.join(objects, landform_field.ROOMS), "wt", encoding="utf-8") as handle:
                json.dump({"rooms": {}}, handle)
            return "made up"

        def trial(_args, _objects, _settle, name, _before, initials):
            self.assertEqual(list(initials), ran)
            initials[name] = True
            ran.append(name)
            return {"1": 0.5}

        environ = {"SCRATCH": os.path.join(folder, "scratch"), "MUME_CACHE": os.path.join(folder, "cache"), "MUME_BAKE_STORE": os.path.join(folder, "none.sqlite")}
        args = types.SimpleNamespace(map=os.path.join(folder, "map"), arda=os.path.join(folder, "arda"), out=folder)
        with mock.patch.dict(os.environ, environ), mock.patch.object(heights_step, "settle_of", return_value={}), \
                mock.patch.object(heights_step.land_compile, "compile_into", compile_into), mock.patch.object(heights_step, "trial", trial), \
                mock.patch.object(heights_step, "solved", side_effect=StopIteration) as real:
            objects = store_paths.scratch_dir("land-objects-")
            with self.assertRaises(StopIteration):
                heights_step.bake(args, objects)
            self.assertEqual(list(real.call_args.args[-1]), ran)
        return ran

    def test_objects_compiled_otherwise_run_the_trial_passes_again(self):
        with tempfile.TemporaryDirectory() as folder:
            for name in ("map", "arda"):
                os.makedirs(os.path.join(folder, name))
            self.assertEqual(self.run_step(folder, ["1"]), list(pieces.TRIALS))
            self.assertEqual(self.run_step(folder, ["1"]), [])
            self.assertEqual(self.run_step(folder, ["2"]), list(pieces.TRIALS))


class FloorShifts(unittest.TestCase):
    def test_a_room_the_land_moved_is_shifted_by_what_it_moved(self):
        floors = stamped_floors({"1": {"floor": 3.5}, "2": {"floor": 2.0}}, {})
        self.assertEqual(floor_shifts({"1": 3.0, "2": 2.0}, floors).get("1"), 0.5)


class Row(unittest.TestCase):
    def test_the_step_hands_on_kinds_and_one_file_and_step_5_reads_no_file_of_it(self):
        heights, land = recipe.RELEASE_STEPS[recipe.HEIGHTS_STEP], recipe.RELEASE_STEPS[recipe.LAND_STEP]
        self.assertEqual([name for name in heights.writes if isinstance(name, str)], [pieces.GROUND_FILE])
        self.assertEqual([row for row in land.reads if row[0] == recipe.HEIGHTS_STEP], [])
        for kind in pieces.KINDS:
            self.assertIn(("store", kind), heights.writes)
            self.assertIn(("store", kind), land.reads)
            self.assertNotIn(("store", kind), land.writes)


if __name__ == "__main__":
    unittest.main()
