"""bake/planes/planes_keep.py: the planes tiles are keyed on what a tile reads (TILE_READS), and a tile reads its inputs through TileInputs.

    python3 -m unittest tests.test_planes_keep
"""
import dataclasses
import json
import os
import pickle
import sys
import tempfile
import types
import unittest
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.planes import planes_keep  # noqa: E402
from bake.shared import store as store_mod  # noqa: E402
from bake.shared.grid import FINE  # noqa: E402
from bake.planes.planes_context import PlanesContext  # noqa: E402
from bake.planes.planes_keep import TileInputs, TileReadError  # noqa: E402
from tests import plane_tiles_sample  # noqa: E402


class Table(unittest.TestCase):
    def test_every_context_field_has_a_row(self):
        names = {"pc." + f.name for f in dataclasses.fields(PlanesContext)}
        rows = {n for n in planes_keep.TILE_READS if n.startswith("pc.")}
        self.assertEqual(names - rows, set(), "a PlanesContext field with no TILE_READS row")
        self.assertEqual(rows - names, set(), "a TILE_READS row for a field the context does not have")

    def test_a_name_outside_the_table_raises(self):
        got = planes_keep.Inputs({"1"}, (4, 4))
        with self.assertRaises(TileReadError):
            got.add("in.something_new", [1])
        with self.assertRaises(TileReadError):
            TileInputs({"something_new": 1}).get("something_new")

    def test_a_tile_that_reads_a_not_read_name_raises(self):
        view = TileInputs({"levels": {"rooms": {}, "spaces": {}}, "info": {}})
        self.assertEqual(view["info"], {})
        with self.assertRaises(TileReadError):
            view.get("levels")
        with self.assertRaises(TileReadError):
            view["levels"]
        self.assertEqual(view.read, {"info"})

    def test_a_tiles_whole_build_reads_no_name_the_table_marks_not_read(self):
        from bake.surface import surface_bake as sb
        box = {"west": 0, "east": 15, "south": 0, "north": 7}
        rooms = [{"id": str(x), "x": x, "y": 3, "terrain": "FIELD", "f": 10.0, "exits": [], "sides": "FFFF", "name": "A Field"} for x in range(2, 6)]
        made = sb.synthetic(box, rooms, land=10.0)
        for name, row in planes_keep.TILE_READS.items():
            if name.startswith("in.") and isinstance(row, tuple) and row[0] == planes_keep.NOT_READ:
                made.setdefault(name[3:], {})
        made["levels"] = {"rooms": {"3": {"space": "s", "lift": 3.0}}, "spaces": {}}
        made["lifted"] = ["3"]
        view = TileInputs(made)
        sb.build_constraints(view, 1, lambda m: None, planes_only=True)
        self.assertIn("lifted", view.read)

    def test_a_not_read_name_keys_no_tile(self):
        with self.assertRaises(TileReadError):
            planes_keep.Inputs({"1"}, (4, 4)).add("in.levels", {})

    def test_a_window_reads_the_mountains_inside_its_key_and_raises_outside_it(self):
        from bake.mountain.field import MID, MountainField
        box = {"west": 0, "east": 39, "south": 0, "north": 39}
        side = 40 * FINE
        dice = np.random.default_rng(5)
        grids = [dice.random((40 * MID, 40 * MID), np.float32) for _ in range(2)]
        field = MountainField(box, *grids)
        whole = {"mountain": field, "up_land": None, "up_water": None}
        cells = (15, 20, 15, 20)
        seen = planes_keep.seen_whole(whole, cells)["mountain"]
        j0, j1, i0, i1 = planes_keep.window_of(cells, box, (side, side), planes_keep.READ_CELLS - 1)
        self.assertTrue(np.array_equal(seen.block(j0, j1, i0, i1), field.block(j0, j1, i0, i1)))
        self.assertTrue(np.array_equal(seen.share_block(j0, j1, i0, i1), field.share_block(j0, j1, i0, i1)))
        corners = np.array([j0, j1 - 1]), np.array([i0, i1 - 1])
        self.assertTrue(np.array_equal(seen.at(*corners), field.at(*corners)))
        for win in ((j0 - 1, j1, i0, i1), (j0, j1 + 1, i0, i1), (j0, j1, i0 - 1, i1), (j0, j1, i0, i1 + 1)):
            for read in (seen.block, seen.share_block):
                with self.assertRaises(TileReadError):
                    read(*win)
        with self.assertRaises(TileReadError):
            seen.at(np.array([j0 - 1]), np.array([i0]))
        before = field.block(j0, j1, i0, i1)
        outside = np.ones((side, side), bool)
        a, b, c, d = planes_keep.window_of(cells, box, (side, side))
        outside[a:b, c:d] = False
        far = [np.where(outside[::FINE // MID, ::FINE // MID], grid + 1.0, grid).astype(np.float32) for grid in grids]
        self.assertTrue(np.array_equal(MountainField(box, *far).block(j0, j1, i0, i1), before))
        self.assertIsNone(planes_keep.seen_whole(dict(whole, mountain=None), cells)["mountain"])

    def test_a_replaced_view_reads_its_own_and_records_into_the_same_set(self):
        view = TileInputs({"specs": [1, 2], "info": {}})
        sub = view.replaced(specs=[1])
        self.assertEqual(sub["specs"], [1])
        self.assertEqual(view["specs"], [1, 2])
        self.assertIs(sub.read, view.read)

    def test_a_region_refuses_the_plain_dict(self):
        from bake.planes.planes_region import RegionContext
        with self.assertRaises(TypeError):
            RegionContext(None, None, "T000", {}, {}, None)

    def test_a_record_reaches_every_room_it_names_at_any_depth(self):
        got = planes_keep.Inputs({"1", "2", "3", "9"}, (4, 4))
        got.add("pc.saddles", [{"top": "1", "crossing": "2", "members": ["3"], "seat": 0.5}])
        self.assertEqual(set(got.fields["pc.saddles"]), {"1", "2", "3"})

    def test_a_record_naming_no_room_is_read_by_every_tile(self):
        got = planes_keep.Inputs({"1"}, (4, 4))
        got.add("pc.crests", [{"line": ["77"], "rooms": {}}])
        self.assertIn("pc.crests", got.ctx)

    def test_the_records_made_on_the_pool_equal_the_ones_made_in_turn(self):
        rooms = {str(n) for n in range(60)}
        got = planes_keep.Inputs(rooms, (4, 4))
        got.add("pc.saddles", [{"top": str(n), "crossing": str((n * 7) % 60), "members": [str((n * 3) % 60)], "seat": n / 7.0}
                               for n in range(60)])
        got.add("in.sea_cliffs", [[str(n), "north"] for n in range(0, 60, 3)])
        with mock.patch.dict(os.environ, {"BAKE_PIECE_WORKERS": "1"}):
            one = got.rooms()
        with mock.patch.dict(os.environ, {"BAKE_PIECE_WORKERS": "4"}):
            many = got.rooms()
        self.assertEqual(list(many.items()), list(one.items()))
        self.assertEqual(len(one), 60)

    def test_a_side_list_names_its_room(self):
        got = planes_keep.Inputs({"1", "2"}, (4, 4))
        got.add("in.sea_cliffs", [["1", "north"]])
        self.assertEqual(set(got.fields["in.sea_cliffs"]), {"1"})
        self.assertNotIn("in.sea_cliffs", got.ctx)


class Outcomes(unittest.TestCase):
    """Rule 2.5: equal results are equal bytes."""

    def result(self, name, land):
        return {"rooms": {"1": {"terrain": name, "exits": [("north", [name], [])]}, "2": {"terrain": name}}, "land": land, "held": ["1", "2"]}

    def test_equal_values_are_equal_bytes_whichever_objects_they_share(self):
        land = np.arange(12, dtype=np.float32).reshape(3, 4)
        name = "forest"
        want = planes_keep.outcome_bytes({"met": 1}, self.result(name, land))
        apart = self.result(name, land)
        apart["rooms"]["2"]["terrain"] = "".join(list(name))
        by_pickle = pickle.loads(pickle.dumps(self.result(name, land), protocol=5))
        for other in (apart, by_pickle, self.result(name, np.asfortranarray(land)), self.result(name, np.repeat(land, 2, axis=1)[:, ::2])):
            self.assertEqual(planes_keep.outcome_bytes({"met": 1}, other), want)
        moved = land.copy()
        moved[2, 3] = np.nextafter(moved[2, 3], np.float32(99))
        self.assertNotEqual(planes_keep.outcome_bytes({"met": 1}, self.result(name, moved)), want)

    def test_a_result_read_back_is_the_result(self):
        land = np.arange(12, dtype=np.float32).reshape(3, 4)
        rep, res = planes_keep.outcome_of(planes_keep.outcome_bytes({"met": 1}, self.result("forest", land)))
        self.assertEqual(rep, {"met": 1})
        self.assertTrue(np.array_equal(res.pop("land"), land))
        want = self.result("forest", land)
        want.pop("land")
        self.assertEqual(res, want)

    def test_a_result_with_a_set_is_refused(self):
        with self.assertRaises(TypeError):
            planes_keep.outcome_bytes({}, {"game": {"held": {"1", "2"}}})


TILES = [(0, 69, 0, 69), (70, 139, 0, 69), (140, 209, 0, 69)]
BOX = {"west": 0, "north": 70, "east": 210, "south": 0}
SHAPE = (71 * FINE, 211 * FINE)


class Wakes(unittest.TestCase):
    """Three tiles side by side; room 1 in the first, room 2 in the third (each grown by planes_faces.READ_CELLS stays in its own tile)."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        t = self.tmp.name
        self.world = os.path.join(t, "world")
        os.makedirs(self.world)
        with open(os.path.join(self.world, "world.json"), "w") as handle:
            json.dump({"height_fine": {"height": SHAPE[0], "width": SHAPE[1]}, "box": BOX}, handle)
        with open(os.path.join(self.world, "heights.json"), "w") as handle:
            json.dump({"rooms": {}}, handle)
        with open(os.path.join(self.world, "water.json"), "w") as handle:
            json.dump({"reaches": [], "rooms": {}}, handle)
        self.store = store_mod.Store(os.path.join(t, "p.sqlite"))

    def tearDown(self):
        self.store.close()
        self.tmp.cleanup()

    def inputs(self, **over):
        base = {"map": {"1": {"rect": (10.5, 10.5, 1.0, 1.0)}, "2": {"rect": (180.5, 10.5, 1.0, 1.0)}},
                "specs": [{"id": "1", "rect": (10.5, 10.5, 1.0, 1.0)}, {"id": "2", "rect": (180.5, 10.5, 1.0, 1.0)}],
                "coarse": np.zeros((SHAPE[0] // 4, SHAPE[1] // 4), np.float32), "box": BOX,
                "levels": {"rooms": {"1": {"lift": 0.0}}, "spaces": {}}}
        base.update(over)
        return base

    def keep(self, inputs, planes=None):
        pc = PlanesContext(world=self.world, mapxml="")
        pc.global_planes.update(planes or {"1": (1.0, 0.0, 0.0), "2": (2.0, 0.0, 0.0)})
        whole = {"up_land": types.SimpleNamespace(coarse=inputs["coarse"])}
        today = np.zeros(SHAPE, "<f2"), {}, np.zeros(1, np.float32), np.zeros((0, 4), "<i4")
        return planes_keep.PieceKeep("planes.land", TILES, BOX, lambda m: None,
                                     pc, inputs, {}, self.world, whole, today, store=self.store)

    def make(self, kept, k, seen="the land"):
        kept.take(k, seen, planes_keep.outcome_bytes({"k": k}, plane_tiles_sample.blank(TILES[k], BOX)), planes_keep.block_bytes({"key": "block %d" % k}))

    def solve_all(self, kept):
        for k in range(len(TILES)):
            if kept.stands(k, "the land"):
                self.assertEqual(kept.block(k), {"key": "block %d" % k})
                kept.pasted(k, "the land")
            else:
                self.make(kept, k)
        kept.finish()

    def dirty(self, inputs, planes=None):
        kept = self.keep(inputs, planes)
        out = set(range(len(TILES))) - kept.reuse
        self.solve_all(kept)
        return out

    def test_idle_second_run_solves_no_tile(self):
        self.assertEqual(self.dirty(self.inputs()), {0, 1, 2})
        self.assertEqual(self.dirty(self.inputs()), set())

    def test_a_levels_only_change_wakes_no_tile(self):
        self.dirty(self.inputs())
        self.assertEqual(self.dirty(self.inputs(levels={"rooms": {"1": {"lift": 3.0}}, "spaces": {"s": {}}})), set())

    def test_a_moved_plane_wakes_its_rooms_tile_only(self):
        self.dirty(self.inputs())
        self.assertEqual(self.dirty(self.inputs(), planes={"1": (1.5, 0.0, 0.0), "2": (2.0, 0.0, 0.0)}), {0})

    def test_one_rooms_input_wakes_the_tiles_its_rectangle_meets(self):
        self.dirty(self.inputs())
        moved = self.inputs()
        moved["map"] = dict(moved["map"], **{"2": {"rect": (180.5, 10.5, 1.0, 1.0), "name": "moved"}})
        self.assertEqual(self.dirty(moved), {2})

    def test_a_grid_change_wakes_the_tiles_whose_window_holds_it(self):
        self.dirty(self.inputs())
        coarse = np.zeros((SHAPE[0] // 4, SHAPE[1] // 4), np.float32)
        coarse[5, 2] = 1.0
        self.assertEqual(self.dirty(self.inputs(coarse=coarse)), {0})

    def test_a_changed_line_of_the_hands_land_wakes_the_tiles_it_reaches(self):
        def walks(*rows):
            made = self.inputs(walks=[{"rooms": list(pair), "grade": grade} for pair, grade in rows])
            for i, x in (("3", 60.5), ("4", 61.5), ("5", 10.5), ("6", 11.5)):
                made["map"][i] = {"rect": (x, 30.5, 1.0, 1.0)}
                made["specs"].append({"id": i, "rect": (x, 30.5, 1.0, 1.0)})
            return made
        inside, beside = (("5", "6"), 0.4), (("3", "4"), 0.4)
        self.dirty(walks())
        self.assertEqual(self.dirty(walks(inside)), {0})
        self.assertEqual(self.dirty(walks(inside)), set())
        self.assertEqual(self.dirty(walks(inside, beside)), {0, 1})
        self.assertEqual(self.dirty(walks(inside, (("3", "4"), 0.5))), {0, 1})
        self.assertEqual(self.dirty(walks((("3", "4"), 0.5))), {0})
        self.assertEqual(self.dirty(walks()), {0, 1})

    def test_a_moved_summit_wakes_the_tiles_whose_mountains_it_moves(self):
        def mountains(at=None):
            relief = np.zeros((SHAPE[0] // 2, SHAPE[1] // 2), np.float32)
            if at is not None:
                relief[at] = 3.0
            return {"box": BOX, "relief": relief, "share": relief}
        summit = {"id": "LH.6", "cells": [217.0, -28.0]}
        self.dirty(self.inputs(mountain=mountains(), summits=[summit]))
        self.assertEqual(self.dirty(self.inputs(mountain=mountains(), summits=[dict(summit, cells=[217.25, -28.0])])), set())
        self.assertEqual(self.dirty(self.inputs(mountain=mountains((40, 760)), summits=[])), {2})
        self.assertEqual(self.dirty(self.inputs(mountain=mountains(), summits=[])), {2})

    def test_a_stopped_run_keeps_the_tiles_it_committed(self):
        kept = self.keep(self.inputs())
        for k in (0, 1):
            self.make(kept, k)
        kept.rec.close()
        again = self.keep(self.inputs())
        self.assertEqual(set(range(len(TILES))) - again.reuse, {2})
        for k in (0, 1):
            self.assertTrue(again.stands(k, "the land"))
            self.assertEqual(again.outcome(k)[0], {"k": k})
            again.pasted(k, "the land")
        self.make(again, 2)
        again.finish()
        self.assertEqual(self.dirty(self.inputs()), set())

    def test_a_result_stands_only_on_the_land_it_was_solved_on(self):
        self.dirty(self.inputs())
        kept = self.keep(self.inputs())
        self.assertEqual(kept.reuse, {0, 1, 2})
        self.assertEqual([kept.stands(1, seen) for seen in ("the land", "another land")], [True, False])
        kept.rec.close()

    def test_a_block_laid_again_leaves_the_result_as_it_was(self):
        self.dirty(self.inputs())
        kept = self.keep(self.inputs())
        for k in range(len(TILES)):
            self.assertTrue(kept.stands(k, "the land"))
            if k == 1:
                kept.take(k, "the land", None, planes_keep.block_bytes({"key": "another"}))
            else:
                kept.pasted(k, "the land")
        kept.finish()
        self.assertEqual((kept.solved, kept.laid), (set(), {1}))
        again = self.keep(self.inputs())
        self.assertEqual(again.reuse, {0, 1, 2})
        self.assertEqual(([again.block(k)["key"] for k in range(3)], again.outcome(1)[0]), (["block 0", "another", "block 2"], {"k": 1}))
        again.rec.close()


if __name__ == "__main__":
    unittest.main()
