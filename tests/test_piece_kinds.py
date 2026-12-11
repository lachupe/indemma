import ast
import inspect
import sys
import textwrap
import unittest
from contextlib import redirect_stderr
from io import StringIO
from pathlib import Path
from types import SimpleNamespace
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

from bake import recipe, step_run
from bake.edge_land import land_cells_step, side_banks, transform_edge_land
from bake.edges import edge_pieces, per_room, transform_edges
from bake.facts import transform_facts
from bake.far import far_levels, far_packed
from bake.inputs import ingest
from bake.land import land_pieces, relief_land, solve_regions
from bake.land_inputs import land_inputs
from bake.layout import baked_layout, transform_layout
from bake.layout_rooms import transform_layout_rooms
from bake.mountain import field
from bake.paint import paint_stage
from bake.people import transform_people
from bake.planes import join_pieces, planes_keep
from bake.rooms import transform_rooms
from bake.shared import code_ran, manifest, surface_pieces, tile_keep, tile_pieces
from bake.side_pieces import frame_land, side_frames, side_keys, side_pieces
from bake.surface import surface_bake, surface_blades, surface_borders, surface_rivers
from bake.tools import verify
from bake.water import water_bake, water_pieces, water_verdict

import planes_join
import planes_faces_stage
import world_bake


def syntax(source):
    return ast.parse(textwrap.dedent(inspect.getsource(source)))


def args_of(tree, names, index=0):
    return [node.args[index] for node in ast.walk(tree) if isinstance(node, ast.Call) and ast.unparse(node.func) in names]


def value(node, scope):
    if isinstance(node, ast.Name):
        return scope[node.id]
    if isinstance(node, ast.Attribute):
        return getattr(value(node.value, scope), node.attr)
    if isinstance(node, ast.BinOp) and isinstance(node.op, ast.Add):
        return value(node.left, scope) + value(node.right, scope)
    return ast.literal_eval(node)


def kinds_at(source, names, index=0, **bindings):
    scope = source.__dict__ if inspect.ismodule(source) else source.__globals__
    return {value(arg, scope | bindings) for arg in args_of(syntax(source), names, index)}


def piece_keys(*writers):
    for writer in writers:
        for node in ast.walk(syntax(writer)):
            if isinstance(node, ast.DictComp):
                keys = [node.key]
            elif isinstance(node, ast.Dict):
                keys = node.keys
            elif isinstance(node, ast.Subscript) and isinstance(node.ctx, ast.Store):
                keys = [node.slice]
            elif isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute) and node.func.attr == "setdefault":
                keys = node.args[:1]
            else:
                continue
            for key in keys:
                if isinstance(key, ast.Tuple):
                    yield value(key.elts[0], writer.__globals__)


class WriterKinds(unittest.TestCase):
    def assert_owner(self, step, kinds):
        self.assertTrue(kinds, step)
        for kind in sorted(set(kinds)):
            with self.subTest(step=step, kind=kind):
                self.assertEqual(manifest.piece_owner(kind), step)

    def test_ingest_and_transformers(self):
        self.assert_owner(ingest.BY, kinds_at(ingest.ingest, {"_sync"}, 1))
        for transform in (transform_people, transform_facts, transform_rooms):
            self.assert_owner(transform.NAME, set(piece_keys(transform.compute)))
        self.assert_owner(transform_layout_rooms.NAME, set(piece_keys(transform_layout_rooms.pieces)))
        self.assert_owner(transform_edges.NAME, set(piece_keys(
            per_room.facts_of, per_room.record_unit, per_room.room_unit, per_room.frame_unit, per_room.sums, per_room.run,
        )) | kinds_at(edge_pieces.split, {"put"}))
        sections = {name: {} for name in baked_layout.SECTIONS}
        for path in baked_layout.PATHS:
            target = sections
            for name in path.split("/"):
                target = target.setdefault(name, {})
            target["fixture"] = {"x": 1}
        self.assert_owner(transform_layout.NAME, {kind for kind, _ in baked_layout.split(sections)}
                          | kinds_at(transform_layout.export, {"tx.put"}))

    def test_steps_with_fixed_kinds(self):
        for step, source, writes in (
            (land_cells_step.NAME, land_cells_step.put, {"d.put"}),
            (side_banks.NAME, side_banks.put, {"d.put"}),
            (transform_edge_land.NAME, transform_edge_land.run_step, {"d.put"}),
            (field.STEP, field.MountainField.build, {"d.put"}),
            (far_levels.STEP, far_levels.draw_step, {"record.d.put"}),
            (side_keys.FIRST, side_keys.Memo.first, {"d.put"}),
            (side_keys.PLAN, side_keys.Memo.laid, {"p.put"}),
            (side_keys.LAID, side_keys.Memo.laid, {"d.put"}),
            (side_keys.MODELS, side_keys.Memo.finish, {"d.put"}),
            (verify.STEP, verify, {"self.d.put"}),
        ):
            self.assert_owner(step, kinds_at(source, writes))
        view = next(node for node in ast.walk(syntax(side_keys.Memo.view)) if isinstance(node, ast.For)
                    and isinstance(node.target, ast.Tuple) and node.target.elts[0].id == "kind")
        self.assert_owner(side_keys.VIEW, {value(pair.elts[0], vars(side_keys)) for pair in view.iter.elts})

    def test_surface_and_water(self):
        for source in (surface_bake, surface_blades, surface_borders, surface_rivers, water_bake, water_pieces):
            self.assert_owner(surface_pieces.STEP, kinds_at(source, {"pieces.put"}, wp=water_pieces))
        constraints = kinds_at(surface_bake, {"by_piece"}, 1) | kinds_at(surface_bake.fill_coarse, {"constraint_pieces.put"}, 1)
        self.assert_owner(surface_pieces.STEP, constraints | {water_verdict.SheetPieces.KIND})

    def test_derived_tile_and_land_kinds(self):
        world = ast.parse((ROOT / "tools/world_bake.py").read_text())
        tile_names = [node for node in ast.walk(world) if isinstance(node, ast.BinOp) and isinstance(node.right, ast.Attribute)
                      and ast.unparse(node.right) == "args.tile_pieces"]
        for tier in ("release-land", "release-world"):
            argv = recipe.command(tier, "map", "out", snapshot_run="fixture")
            stage = argv[argv.index("--tile-pieces") + 1]
            args = SimpleNamespace(tile_pieces=stage)
            planes = tile_keep.planes_keep_of(args)["store"]
            steps = [value(node, {"args": args}) for node in tile_names]
            for step in [*steps, planes, far_levels.STEP, far_packed.PACKED, land_inputs.STEP]:
                rec = object.__new__(tile_pieces.TileRecords)
                rec.step, rec.source, rec.tiles = step, None, []
                rec.d = mock.Mock()
                rec.d.store.reader.return_value.keys.return_value = []
                rec.plan(["tile"], rooms={"room": 1}, ledges={"ledge": 1}, ctx={"ctx": 1})
                rec.finish({"tile": b"data"}, order=["tile"])
                self.assert_owner(step, {call.args[0] for call in rec.d.put.call_args_list} | {code_ran.kind_of(step)})
            plane_kinds = args_of(syntax(planes_keep.PieceKeep.finish), {"d.put"})
            self.assert_owner(planes, {rec.kind(value(arg.args[0], vars(planes_keep)), planes) for arg in plane_kinds})
            for trial, shifts in ((False, None), (True, None), (True, "first")):
                args.story_shifts_only, args.story_shifts = trial, shifts
                window = solve_regions.step_of(args)
                self.assert_owner(window, {solve_regions.kind_of(window), code_ran.kind_of(window)})
                land = land_pieces.step_of(args)
                pieces = object.__new__(land_pieces.StepPieces)
                pieces.step = land
                self.assert_owner(land, {pieces.kind(relief_land.AREA_PIECE), code_ran.kind_of(land)})

    def test_derived_join_and_view_kinds(self):
        names = kinds_at(planes_join.join_tiles, {"pieces"})
        join = syntax(planes_join.join_tiles)
        window, = args_of(join, {"water_verdict.WindowSheets"})
        window_step, = args_of(window, {"land_pieces.StepPieces"})
        sheet_step, = (arg for arg in args_of(join, {"land_pieces.StepPieces"}) if arg is not window_step)
        for stage in ("land", "world"):
            planes = tile_keep.planes_keep_of(SimpleNamespace(tile_pieces=stage))["store"]
            with mock.patch("bake.shared.dirty.Dirty"):
                for step, name in [(planes + ".join", name) for name in names] + [(planes + ".room_planes", "solve")]:
                    patch = join_pieces.Patches(step, name)
                    self.assert_owner(patch.kind, {patch.kind, code_ran.kind_of(patch.kind)})
                sheets = land_pieces.StepPieces(value(sheet_step, {"store": planes}))
                self.assert_owner(sheets.step, {water_verdict.SheetPieces(sheets, {}, None, (0, 0)).KIND, code_ran.kind_of(sheets.step)})
                windows = land_pieces.StepPieces(value(window_step, {"store": planes}))
                self.assert_owner(windows.step, {water_verdict.WindowSheets(windows).kind, code_ran.kind_of(windows.step)})
        stages = set().union(*(kinds_at(mod, {"memo.by_view"}) for mod in (frame_land, side_frames, side_pieces)))
        for step in stages:
            memo = side_keys.Memo(None)
            with mock.patch.object(side_keys, "Dirty") as dirty, mock.patch.object(side_keys, "pack", side_effect=lambda data: data), \
                    mock.patch.object(side_keys, "unpack", side_effect=lambda data: data), mock.patch.object(memo, "models_changed", return_value=False):
                view, result = mock.Mock(), mock.Mock()
                dirty.side_effect = [view, result]
                view.all_bytes.return_value = result.all_bytes.return_value = {}
                memo.by_view(step, {"key": b"view"}, compute_many=lambda keys: {key: {} for key in keys})
                for created, writer in zip(dirty.call_args_list, (view, result)):
                    owner = created.args[0]
                    self.assert_owner(owner, {call.args[0] for call in writer.put.call_args_list} | {code_ran.kind_of(owner)})

    def test_release_receipts_and_code_records(self):
        for tag, step in recipe.RELEASE_STEPS.items():
            with self.subTest(tag=tag):
                self.assertEqual(manifest.piece_owner(step_run.kind_of(tag)), None if step.always else step_run.step_name(tag))
        for step in (*manifest.STEP_CODE, *manifest.TOOL_CODE):
            self.assert_owner(step, {code_ran.kind_of(step)})


class NamespaceArguments(unittest.TestCase):
    def test_release_recipe_names_are_accepted_by_the_writers(self):
        for tier in ("release-land", "release-world"):
            with self.subTest(tier=tier):
                command = recipe.command(tier, "map", "out", settle="settle", census="census", ledges="ledges", snapshot_run="fixture")
                args = world_bake.argument_parser().parse_args(command[2:])
                with mock.patch.object(planes_faces_stage, "run", return_value={"failed": []}) as planes:
                    planes_faces_stage.main(["out", "--inputs", "inputs", "--map", "map", *tile_keep.planes_flags(args)])
                self.assertEqual(planes.call_args.kwargs["keep"], tile_keep.planes_keep_of(args))
                paint_step = "paint." + args.tile_pieces
                with mock.patch.object(paint_stage, "run") as paint:
                    paint_stage.main(["out", "--inputs", "inputs", "--tiles-store", paint_step])
                self.assertEqual(paint.call_args.kwargs["store_step"], paint_step)

    def test_undeclared_names_are_refused_during_argument_parsing(self):
        planes_args = ["out", "--inputs", "inputs", "--map", "map"]
        jobs = (
            (world_bake.main, ["--tile-pieces", "review.v2"]),
            (planes_faces_stage.main, [*planes_args, "--tiles-store", "planes.review.v2"]),
            (planes_faces_stage.main, [*planes_args, "--tiles-store", "planes.world", "--tiles-store-base", "planes.retired"]),
            (paint_stage.main, ["out", "--inputs", "inputs", "--tiles-store", "paint.review.v2"]),
            (step_run.main, ["run", "--tag", "retired", "--work", "work", "--log", "log", "--", "command"]),
        )
        for main, args in jobs:
            with self.subTest(args=args), redirect_stderr(StringIO()) as errors, self.assertRaises(SystemExit) as caught:
                main(args)
            self.assertEqual(caught.exception.code, 2)
            self.assertIn("invalid choice", errors.getvalue())


if __name__ == "__main__":
    unittest.main()
