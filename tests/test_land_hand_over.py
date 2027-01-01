import json
import os
import pickle
import sys
import tempfile
import unittest
from types import SimpleNamespace
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import recipe, world_bake  # noqa: E402
from bake.inputs import hand_receipts  # noqa: E402
from bake.land import side_ground  # noqa: E402
from bake.rooms import room_floors  # noqa: E402
from bake.shared import land_surface_pieces, pool_size, step_record, world_io  # noqa: E402
from bake.shared.store import ENV as STORE_ENV  # noqa: E402
from bake.shared.store import Store  # noqa: E402
from bake.side_pieces import side_land  # noqa: E402
from bake.surface import constraint_pieces  # noqa: E402

MAP = "/nowhere/map.xml"


def context(*flags, finished=None):
    args = world_bake.argument_parser().parse_args(["--map", MAP, "--out", "/nowhere/out", "--planes-faces", "off", *flags])
    return SimpleNamespace(args=args, planes_dump="/dump", fine_extra={"surface": True}, rooms={}, spaces={}, solve={}, finished=finished, _edges_table={}, beside=mock.Mock())


class AfterThePlanes(unittest.TestCase):
    def run_stage(self, ctx, side=None):
        with mock.patch.object(world_bake.os.path, "exists", return_value=True), \
                mock.patch.object(world_bake, "paint_after_planes") as paint, \
                mock.patch.object(world_bake, "ways_store", return_value=("/store", "/scratch")), \
                mock.patch.object(world_bake.side_pieces, "after_planes", side or mock.Mock()) as sides, \
                mock.patch.object(world_bake.cave_shell, "in_bake") as shell, \
                mock.patch("bake.surface.cover_stage.run") as cover, \
                mock.patch.object(world_bake, "log"), mock.patch.object(world_bake.shutil, "rmtree"), \
                mock.patch("bake.planes.sites.write"), mock.patch("bake.play_zones.write") as zones, \
                mock.patch("bake.cave_shell.rooms.floor_rooms"), mock.patch("bake.rooms.room_floors.write"):
            world_bake.planes_stage(ctx)
        return {"paint": paint, "cover": cover, "sides": sides, "shell": shell, "play zones": zones}

    def test_the_release_stops_at_the_land_and_a_baseline_goes_on(self):
        for name, call in self.run_stage(context("--tile-pieces")).items():
            self.assertEqual(call.call_count, 0, name)
        for name, call in self.run_stage(context()).items():
            self.assertEqual(call.call_count, 1, name)

    def test_a_baselines_sides_answer_in_the_storys_receipt_book(self):
        book = {}
        with mock.patch.object(world_bake.hand_receipts, "write") as write:
            sides = self.run_stage(context(finished={"receipts": book}))["sides"]
        self.assertIs(sides.call_args.args[4], book)
        write.assert_called_once_with("/nowhere/out", book)

    def test_a_side_rule_that_fails_stops_the_baseline(self):
        with self.assertRaises(SystemExit):
            self.run_stage(context(), mock.Mock(side_effect=SystemExit("side pieces: 1 rule failures")))


class HandOver(unittest.TestCase):
    def test_the_land_stays_a_file_what_another_step_writes_leaves_and_each_piece_is_put(self):
        with tempfile.TemporaryDirectory() as tmp:
            out, dump, path = os.path.join(tmp, "out"), os.path.join(tmp, "inputs.pkl"), os.path.join(tmp, "pieces.sqlite")
            os.makedirs(out)
            for name in set(recipe.LAND_FILES) | set(land_surface_pieces.LAND_FILES) | {"world.json", "world.var", "edges.json.gz", "corridors.bin"}:
                with open(os.path.join(out, name), "wb") as handle:
                    handle.write(name.encode())
            with open(os.path.join(out, "mouth_seats.json"), "w", encoding="utf-8") as handle:
                json.dump({}, handle)
            with open(os.path.join(out, room_floors.FILE), "w", encoding="utf-8") as handle:
                json.dump({"rooms": {"1": "planks", "2": "earth"}}, handle)
            with open(dump, "wb") as handle:
                pickle.dump({"mode": "release"}, handle)
            ctx = context("--tile-pieces", finished={"receipts": {"rows": []}})
            ctx.args.out, ctx.planes_dump = out, dump
            ctx.side_ground = side_ground.ground_of({"1": 2.0, "2": 3.0}, {"1": "crown"}, {"2"}, set(), {"2": {"terrain": "FIELD", "ground": "land"}})
            edges = {"edges": [{"key": "1|2", "kind": "closed", "coarse": "wood"}, {"key": "2|3", "kind": "open"}]}
            with mock.patch.dict(os.environ, {STORE_ENV: path}), mock.patch.object(world_bake, "write_twins"), mock.patch.object(world_bake, "log"), \
                    mock.patch.object(world_io, "edge_table", return_value=edges), mock.patch.object(world_bake.subprocess, "Popen") as popen:
                world_bake.ask_land_sides(ctx)
                (name, begin), = [call.args for call in ctx.beside.start.call_args_list]
                begin(preexec_fn=None)
                self.assertEqual(world_bake.hand_over(ctx), 0)
            self.assertEqual(set(os.listdir(out)) & {"world.json", "world.var", "edges.json.gz", "corridors.bin"}, set())
            self.assertEqual((name, name in pool_size.FLOOR_MB), ("land_sides", True))
            self.assertEqual(popen.call_args.args[0][-4:], [step_record.ASK, "bake.side_pieces.land_sides", os.path.join(out, side_land.TAKEN), MAP])
            self.assertLessEqual(set(recipe.LAND_FILES), set(os.listdir(out)))
            store = Store(path)
            self.addCleanup(store.close)
            held = store.reader()
            self.assertEqual(side_ground.read(held), ({"1": {"floor": 2.0, "landform": "crown"}, "2": {"floor": 3.0, "hill": True, "dry": {"terrain": "FIELD", "ground": "land"}}}, {"1|2": {"coarse": "wood"}}))
            self.assertEqual(held.all(room_floors.KIND), {"1": "planks", "2": "earth"})
            self.assertEqual(constraint_pieces.inputs_of(held, "world"), {"mode": "release"})
            self.assertEqual(hand_receipts.book_of(held, "world"), {"rows": []})
            for name in (world_io.META, world_io.SURFACE):
                self.assertEqual(world_io.file_of(held, name, "world"), name.encode())
            self.assertEqual(sorted(held.keys(land_surface_pieces.kind("land"))), sorted(land_surface_pieces.LAND_FILES))
            handed = {kind for (kind,) in store.db.execute("SELECT DISTINCT kind FROM piece")}
            self.assertEqual(handed, set(recipe.HANDED_KINDS))

    def test_the_ground_is_put_then_the_surfaces_writer_let_go_then_the_question_asked(self):
        order, ctx = mock.Mock(), context("--tile-pieces")
        ctx.beside, ctx.side_ground = order.beside, {"1": {"floor": 2.0}}
        order.put.side_effect = side_ground.put
        with tempfile.TemporaryDirectory() as tmp, mock.patch.dict(os.environ, {STORE_ENV: os.path.join(tmp, "pieces.sqlite")}), \
                mock.patch.object(world_io, "edge_table", return_value={"edges": []}), mock.patch.object(side_ground, "put", order.put):
            world_bake.ask_land_sides(ctx)
        self.assertEqual([call[0] for call in order.mock_calls], ["put", "beside.let_go", "beside.start"])
        order.beside.let_go.assert_called_once_with("land_keep.surface")

    def test_equal_inputs_are_one_piece_whichever_objects_they_share(self):
        def inputs(name, water):
            return {"info": {name: 1.5}, "map": [{"id": name, "water_body": water, "rect": (1, 2)}, {"id": "2", "water_body": water}]}
        room = "900004"
        with tempfile.TemporaryDirectory() as tmp:
            store = Store(os.path.join(tmp, "pieces.sqlite"))
            self.addCleanup(store.close)
            made = constraint_pieces.put_inputs(store, inputs(room, room), "world")
            read_back = constraint_pieces.put_inputs(store, inputs(room, "".join(list(room))), "world")
            self.assertEqual((made["changed"], read_back["changed"]), (1, 0))
            self.assertEqual(constraint_pieces.inputs_of(store.reader(), "world"), inputs(room, room))


if __name__ == "__main__":
    unittest.main()
