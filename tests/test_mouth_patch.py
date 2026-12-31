"""A mouth hidden on its face leaves the baked land, cuts and rock as they were, and its patch over them gives what an open mouth of the
same site gives (FIX.2069; bake/planes/mouth_patch.py)."""
import json
import os
import sys
import tempfile
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.planes import mouth_land as ml  # noqa: E402
from bake.planes import mouth_patch, small_seats  # noqa: E402
from bake.shared import world_io  # noqa: E402
from tests import test_small_seats  # noqa: E402
from tests.test_mouth_land import BOX, PLATE, SHAPE, flanked, many_mouths  # noqa: E402


def core(room="100"):
    return (room, (42, 46, 42, 46))


def laid(value, hidden, holds=None, land=None):
    """(land, cuts, rock, rows) of one mouth on PLATE's north side."""
    fine = flanked(np.full(SHAPE, 15.0, np.float32)) if land is None else land.copy()
    cuts, rock = np.zeros(SHAPE, np.uint8), np.zeros((SHAPE[0] // 4, SHAPE[1] // 4, 2), np.uint8)
    mouth = {"key": "a", "room": "100", "side": "n", "value": value, **({"hidden": True} if hidden else {})}
    rows, _laid = ml.lay_all([mouth], {"100": PLATE}, fine, BOX, np.zeros(SHAPE, bool), [core()], [], cuts=cuts, rock=rock, **({"holds": holds} if holds else {}))
    return fine, cuts, rock, rows


def found(fine, cuts, rock, rows):
    out = fine.copy(), cuts.copy(), rock.copy()
    for row in rows:
        for grid, part in zip(out, ("h", "c", "r"), strict=True):
            mouth_patch.write(grid, (row.get("patch") or {}).get(part))
    return out


class Hidden(unittest.TestCase):
    def check(self, value):
        plain = flanked(np.full(SHAPE, 15.0, np.float32))
        open_ = laid(value, False)
        self.assertFalse(np.array_equal(open_[0], plain), "the open mouth lays land")
        fine, cuts, rock, rows = laid(value, True)
        np.testing.assert_array_equal(fine, plain)
        self.assertFalse(cuts.any())
        self.assertFalse(rock.any())
        land, bits, stone = found(fine, cuts, rock, rows)
        np.testing.assert_array_equal(mouth_patch.stored(land), mouth_patch.stored(open_[0]))
        np.testing.assert_array_equal(bits, open_[1])
        np.testing.assert_array_equal(stone, open_[2])
        self.assertEqual([r.get("seat") for r in rows], [r.get("seat") for r in open_[3]])
        self.assertEqual([r.get("footprint") for r in rows], [r.get("footprint") for r in open_[3]])
        return open_

    def test_every_value_is_plain_and_the_patch_gives_the_open_mouths_land(self):
        for value in ml.RAISING:
            with self.subTest(value):
                self.check(value)
        self.assertTrue(self.check("outcrop")[1].any(), "a rock mouth has cuts to carry")
        self.assertTrue(self.check("rock_face")[2].any(), "and rock texels")

    def test_the_doors_threshold_is_in_the_patch_and_not_in_the_land(self):
        def hold(fine):
            fine[36:40, 42:46] = 14.5
        window = (36, 40, 42, 46)
        plain = flanked(np.full(SHAPE, 15.0, np.float32))
        held = plain.copy()
        hold(held)
        open_ = laid("outcrop", False, land=held)
        fine, cuts, rock, rows = laid("outcrop", True, holds={("100", "n"): (window, hold)})
        np.testing.assert_array_equal(fine, plain)
        np.testing.assert_array_equal(mouth_patch.stored(found(fine, cuts, rock, rows)[0]), mouth_patch.stored(open_[0]))

    def test_split_equals_whole(self):
        def lay(workers, check="0"):
            from unittest import mock
            mouths, plates, fine, box, cores = many_mouths()
            mouths = [dict(m, **({"hidden": True} if k % 2 else {})) for k, m in enumerate(mouths)]
            cuts = np.zeros(fine.shape, np.uint8)
            before = fine.copy()
            with mock.patch.dict(os.environ, {"BAKE_PIECE_WORKERS": str(workers), "BAKE_PIECE_CHECK": check}):
                rows, n = ml.lay_all(mouths, plates, fine, box, np.zeros(fine.shape, bool), cores, [], cuts=cuts)
            self.assertFalse(np.array_equal(fine, before))
            return fine.tobytes(), cuts.tobytes(), repr(rows), n
        whole = lay(1)
        self.assertIn("'patch'", whole[2])
        self.assertEqual(lay(4), whole)
        self.assertEqual(lay(4, check="1"), whole)


class Knob(unittest.TestCase):
    def test_the_cut_before_a_hidden_ways_rock_is_in_its_patch(self):
        case = test_small_seats.KnobMouth()
        _row, before, cut, _out = case.laid(0.8)
        self.assertFalse(np.array_equal(cut, before), "the open rock's land is cut")
        edge = {"kind": "drawn", "way_kind": "portal", "key": "1:east|2:west", "a": "1", "dir_a": "east", "b": "2", "portal": {"face": "a"}}
        fine = before.copy()
        with tempfile.TemporaryDirectory() as folder:
            world = world_io.as_folder(folder)
            world.dump(ml.SEATS, {"drawn": {"1:east": {"drawn": "knob"}}, "hidden": ["1:east"]})
            small_seats.seat_knobs(world, [edge], {"1": test_small_seats.PLATE}, fine, test_small_seats.BOX, np.zeros(case.SHAPE, bool), [], [],
                                   None, lambda _text: None)
            doc = world.load(ml.SEATS)
        np.testing.assert_array_equal(fine, before)
        self.assertEqual(doc["laid"], {})
        self.assertIn("1:east", doc["hidden_laid"])
        np.testing.assert_array_equal(mouth_patch.stored(mouth_patch.found_land(fine, doc)), mouth_patch.stored(cut))


class Seats(unittest.TestCase):
    def test_the_file_keeps_the_hidden_land_apart_and_found_lists_it_again(self):
        _fine, _cuts, _rock, rows = laid("outcrop", True)
        with tempfile.TemporaryDirectory() as folder:
            ml.write_seats(world_io.as_folder(folder), rows)
            with open(os.path.join(folder, ml.SEATS), encoding="utf-8") as handle:
                doc = json.load(handle)
        key = "100:north"
        self.assertEqual(doc["hidden"], [key])
        self.assertIn(key, doc["seats"])
        self.assertEqual((doc["laid"], doc["raised"]), ({}, {}))
        self.assertIn(key, doc["hidden_laid"])
        self.assertIn(key, doc["hidden_patch"])
        self.assertIn(key, mouth_patch.found_doc(doc)["laid"])

    def test_an_open_things_land_and_another_hidden_footprint_are_left_out(self):
        fine = np.full((8, 8), 15.0, np.float32)
        patch = {"h": "2:1=16,16,16,16,15", "c": "2:1=1,1,1,1"}
        doc = {"laid": {"9:north": "2:2-3"}, "hidden_laid": {"1:north": "2:1-2", "2:north": "2:3-4"},
               "hidden_patch": {"1:north": dict(patch)}}
        mouth_patch.finish(doc, fine)
        self.assertEqual(doc["hidden_patch"]["1:north"], {"h": "2:1=16;2:4=16", "c": "2:1=1;2:4=1"})

    def test_only_a_covered_face_is_hidden_and_its_door_is_not_held(self):
        def edge(covered):
            return {"key": "100:north|7:south", "way_kind": "portal", "a": "100", "dir_a": "north", "discovery": {"secret": True, **covered},
                    "portal": {"mouth": "outcrop", "face": "a"}}
        doors = [{"room": "100", "side": "north"}, {"room": "101", "side": "north"}]
        for covered, hidden in (({"covered_a": True}, True), ({"covered_a": False, "covered_b": True}, False),
                                ({"secret": False}, False)):
            with self.subTest(covered):
                self.assertEqual(ml.mouths_of([edge(covered)])[0].get("hidden", False), hidden)
                self.assertEqual(len(ml.shown_doors(doors, [edge(covered)])), 1 if hidden else 2)


if __name__ == "__main__":
    unittest.main()
