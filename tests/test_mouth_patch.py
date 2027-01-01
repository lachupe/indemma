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

from bake.planes import face_kinds as fk  # noqa: E402
from bake.planes import mouth_choice, mouth_faces, mouth_patch, small_seats  # noqa: E402
from bake.planes import mouth_land as ml  # noqa: E402
from bake.shared import world_io  # noqa: E402
from bake.shared.store import Store  # noqa: E402
from bake.side_pieces import side_small  # noqa: E402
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


class Unfound(unittest.TestCase):
    """A way that is unfound from its face takes nothing of a side away, tried for a seat or not."""

    def test_no_side_is_left_bare_before_a_hidden_ways_rock(self):
        covered = {"kind": "drawn", "way_kind": "portal", "key": "1:north|7:south", "a": "1", "dir_a": "north", "b": "7",
                   "class_pair": "land>into-space", "discovery": {"covered_a": True}, "portal": {"face": "a", "icon": "cave", "mouth": "outcrop"}}
        open_ = dict(covered, key="2:north|8:south", a="2", b="8", discovery={})
        table = mouth_choice.drawn_table([covered, open_], {"unlaid": {"1:north": "no pocket", "2:north": "no pocket"}})
        self.assertEqual({key: row["drawn"] for key, row in table.items()}, {"1:north": "knob", "2:north": "knob"})
        with tempfile.TemporaryDirectory() as folder:
            world = world_io.as_folder(folder)
            world.dump(ml.SEATS, {"drawn": dict(table, **{"3:north": {"drawn": "knob"}}), "hidden": ["3:north"]})
            knobs = side_small.mouth_knobs_of(folder)
        self.assertEqual(set(knobs), {("2", "n")})
        self.assertFalse(side_small.under_mouth({"key": "1:north|", "kind": "closed"}, {}, None, 0, 0, knobs))
        self.assertTrue(side_small.under_mouth({"key": "2:north|", "kind": "closed"}, {}, None, 0, 0, knobs))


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

    def test_a_later_level_pass_leaves_the_skirt_as_it_leaves_an_open_mouths(self):
        plain = flanked(np.full(SHAPE, 15.0, np.float32))
        open_land, _cuts, _rock, open_rows = laid("outcrop", False)
        foot = mouth_patch.masked(SHAPE, ml.runs_text(open_rows[0]["footprint"]))
        _fine, _bits, _stone, rows = laid("outcrop", True)
        with tempfile.TemporaryDirectory() as folder:
            world = world_io.as_folder(folder)
            ml.write_seats(world, rows)
            doc = world.load(ml.SEATS)
        skirt = np.zeros(SHAPE, bool)
        j, i, _v = mouth_patch.points(doc["hidden_patch"]["100:north"]["h"])
        skirt[j, i] = True
        skirt &= ~foot
        self.assertGreater(int(skirt.sum()), 1, "the laying moves land past its footprint")
        one = np.zeros(SHAPE, bool)
        one[tuple(np.argwhere(skirt)[0])] = True
        for name, passed, level, op in (("one raised", one, 25.0, np.maximum), ("many raised", skirt | ~foot, 16.0, np.maximum),
                                        ("one let down", one, 5.0, np.minimum), ("many let down", skirt | ~foot, 14.0, np.minimum)):
            with self.subTest(name):
                last, opened = plain.copy(), open_land.copy()
                last[passed] = op(last[passed], level)
                opened[passed & ~foot] = op(opened[passed & ~foot], level)
                finished = json.loads(json.dumps(doc))
                mouth_patch.finish(finished, last)
                np.testing.assert_array_equal(mouth_patch.stored(mouth_patch.found_land(last, finished)), mouth_patch.stored(opened))

    def test_past_the_footprint_the_last_pass_wins_and_in_it_the_land_as_laid(self):
        fine = np.full((8, 8), 15.0, np.float32)
        fine[2, 1] = 13.0
        fine[2, 3] = 13.0
        fine[2, 5] = 13.0
        doc = {"hidden_laid": {"1:north": "2:1-3"},
               "hidden_patch": {"1:north": {"h": "2:1=16,16,16,16,16", "b": "2:1=15,15,15,15,15"}}}
        held = np.zeros((8, 8), bool)
        held[2, 5] = True
        mouth_patch.finish(doc, fine, held=held)
        self.assertEqual(doc["hidden_patch"]["1:north"], {"h": "2:1=16,16;2:4=16,16"})

    def test_the_footprints_points_the_laying_left_are_in_the_patch(self):
        fine = np.full((8, 8), 15.0, np.float32)
        window = mouth_patch.Window((0, 8, 0, 8), fine, None, None)
        fine[2, 1] = 16.0
        got = window.patch("2:1-3")
        self.assertEqual((got["h"], got["b"]), ("2:1=16,15", "2:1=15,15"))
        self.assertTrue((fine == 15.0).all())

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

    def test_a_covered_cave_way_with_no_mouth_holds_no_threshold_and_its_patch_is_the_threshold_alone(self):
        def edge(covered, **portal):
            return {"key": "100:north|7:south", "kind": "drawn", "way_kind": "portal", "a": "100", "dir_a": "north",
                    "discovery": {"secret": True, "covered_a": covered}, "portal": {"face": "a", **portal}}
        doors = [{"room": "100", "side": "n"}]
        for covered, portal, places in ((True, {"icon": "cave"}, {("100", "n")}), (False, {"icon": "cave"}, set()),
                                        (True, {"icon": "house"}, set())):
            with self.subTest(portal=portal, covered=covered):
                self.assertEqual(ml.hidden_places([edge(covered, **portal)]), places)
                self.assertEqual(len(ml.shown_doors(doors, [edge(covered, **portal)])), 0 if places else 1)
        fine = np.full((16, 16), 15.0, np.float32)

        def hold(grid):
            grid[4:6, 4:6] = 11.0
        patches = ml.doorway_patches(fine, {("100", "n"): ((2, 8, 2, 8), hold), ("101", "n"): ((2, 8, 2, 8), hold)},
                                     [{"room": "101", "side": "n"}])
        self.assertEqual(list(patches), ["100:north"])
        self.assertTrue((fine == 15.0).all())
        with tempfile.TemporaryDirectory() as folder:
            world = world_io.as_folder(folder)
            ml.write_seats(world, [], doorways=patches)
            doc = world.load(ml.SEATS)
        self.assertEqual(doc["hidden"], ["100:north"])
        self.assertTrue((mouth_patch.found_land(fine, doc)[4:6, 4:6] == 11.0).all())

    def test_the_hidden_mouths_land_goes_to_the_store_and_a_way_no_longer_hidden_leaves_it(self):
        with tempfile.TemporaryDirectory() as folder:
            store = Store(os.path.join(folder, "pieces.sqlite"))
            try:
                mouth_patch.put_pieces(store, {"hidden_patch": {"1:north": {"h": "0:0=1"}, "2:east": {"h": "0:1=2"}}})
                mouth_patch.put_pieces(store, {"hidden_patch": {"2:east": {"h": "0:1=3"}}})
                self.assertEqual(store.reader().all(mouth_patch.PIECES), {"2:east": {"h": "0:1=3"}})
            finally:
                store.close()


FACE_CELLS = {(1, 1): "1", (2, 1): "2", (6, 1): "3", (7, 1): "4"}


class Faces(unittest.TestCase):
    """Two hills rooms on a level, a rock face before each one's east side in its patch alone."""

    SIZE = (48, 96)

    def setUp(self):
        self.rooms = {rid: fk.Room(rid, "HILLS", region="dunland") for rid in FACE_CELLS.values()}
        self.fine = np.zeros(self.SIZE, np.float32)
        self.bits = np.zeros(self.SIZE, np.uint8)
        self.patches = {}
        for name, at in (("1:east", 16), ("3:east", 56)):
            self.patches[name] = {"h": ";".join("%d:%d=%s" % (j, at - 6, ",".join(["12"] * 6)) for j in range(8, 16)),
                                  "c": ";".join("%d:%d=1" % (j, at - 1) for j in range(8, 16))}

    def kinds(self, fine, bits, **more):
        return fk.point_kinds(fine, bits, self.rooms, FACE_CELLS, say=lambda _line: None, **more)

    def found(self, name):
        fine, bits = self.fine.copy(), self.bits.copy()
        mouth_patch.write(fine, self.patches[name]["h"])
        mouth_patch.write(bits, self.patches[name]["c"])
        faces, sides, _census = self.kinds(fine, bits, mouths={(name.split(":")[0], "e")})
        return fk.faces_map(faces), sides

    def written(self):
        faces, sides, _census = self.kinds(self.fine, self.bits, mouths=set())
        plain = fk.faces_map(faces)
        fine, bits = self.fine.copy(), self.bits.copy()
        with tempfile.TemporaryDirectory() as folder:
            world = world_io.as_folder(folder)
            world.dump(ml.SEATS, {"hidden_laid": {name: "8:14-16" for name in self.patches}, "hidden_patch": self.patches})
            mouth_faces.write(world, fine, bits, plain, sides, set(), self.kinds, FACE_CELLS)
            doc = world.load(ml.SEATS)
        np.testing.assert_array_equal(fine, self.fine)
        np.testing.assert_array_equal(bits, self.bits)
        return plain, sides, doc["hidden_patch"]

    def test_each_patch_gives_the_faces_of_its_own_found_land_alone(self):
        plain, sides, patches = self.written()
        for name, patch in patches.items():
            with self.subTest(name):
                self.assertEqual({k: patch[k] for k in ("h", "c")}, self.patches[name])
                whole, found_sides = self.found(name)
                self.assertFalse(np.array_equal(whole, plain))
                texels = plain.copy()
                mouth_patch.write(texels, patch["f"])
                np.testing.assert_array_equal(texels, whole)
                for rid in FACE_CELLS.values():
                    words = mouth_faces.chunks(sides.get(rid, {}))
                    said = patch["fw"].get(rid, "")
                    for k in range(0, len(said), 3):
                        words.pop(said[k], None)
                        if said[k + 1] != "-":
                            words[said[k]] = said[k + 1:k + 3]
                    self.assertEqual(words, mouth_faces.chunks(found_sides.get(rid, {})), rid)
                self.assertTrue(patch["fw"])


if __name__ == "__main__":
    unittest.main()
