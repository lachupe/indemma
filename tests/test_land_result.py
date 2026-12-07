"""bake/land_result.py: the land stage read back from the store leaves the context the computed stage leaves, to the byte; a kept result
is taken only under its own digest and whole, and its bytes give back exactly the values packed."""
import argparse
import collections
import contextlib
import copy
import dataclasses
import hashlib
import math
import os
import pickle
import random
import struct
import sys
import tempfile
import time
import types
import unittest
import zlib
from unittest import mock

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(PROJECT, "tools"))

import world_bake  # noqa: E402
from bake import course_joins, horns, knowledge, land_digest, land_lay, land_result, snapshots, story_cache, valleys  # noqa: E402
from bake.relief_land import AREA_PIECE  # noqa: E402
from bake.store import Store  # noqa: E402
from bake.surface_pieces import wrap  # noqa: E402
from tests import test_land_lay  # noqa: E402

LEAVING = ("os.remove", "os.rename", "os.mkdir", "os.rmdir", "os.truncate", "os.chmod", "os.symlink", "os.link", "os.utime", "os.putenv",
           "os.unsetenv", "os.chdir", "os.fork", "os.forkpty", "os.posix_spawn", "os.exec", "os.system", "subprocess.Popen", "shutil.rmtree",
           "shutil.copyfile", "shutil.copytree", "shutil.move", "sqlite3.connect", "socket.connect", "socket.bind")
WRITING = os.O_WRONLY | os.O_RDWR | os.O_CREAT | os.O_TRUNC | os.O_APPEND
TRACE = []


def _traced(event, arguments):
    if not TRACE:
        return
    if event == "open":
        target, mode, flags = arguments
        if (isinstance(flags, int) and flags & WRITING) or (isinstance(mode, str) and set(mode) & set("wax+")):
            TRACE[-1].append((event, str(target)))
    elif event in LEAVING:
        TRACE[-1].append((event, str(arguments[0]) if arguments else ""))


HOOKED = []


@contextlib.contextmanager
def traced():
    if not HOOKED:
        sys.addaudithook(_traced)
        HOOKED.append(True)
    TRACE.append([])
    try:
        yield TRACE[-1]
    finally:
        TRACE.pop()


def modules_state():
    bound, held = {}, {}
    for name, module in sorted(sys.modules.items()):
        path = getattr(module, "__file__", None)
        if not isinstance(module, types.ModuleType) or not path or os.path.dirname(os.path.abspath(path)) == HERE or not os.path.abspath(path).startswith(PROJECT + os.sep):
            continue
        for key, value in vars(module).items():
            bound[(name, key)] = id(value)
            if isinstance(value, np.ndarray):
                held[(name, key)] = shown(value)
            elif isinstance(value, (dict, list, set, bytearray, collections.deque)):
                try:
                    held[(name, key)] = pickle.dumps(value)
                except Exception:
                    held[(name, key)] = repr(value)
    return bound, held


COMPUTING = ((world_bake, "coarse_land"), (land_lay, "laid"), (land_lay, "blended"), (world_bake, "relief_land_kept"), (world_bake, "area_land"),
             (world_bake, "drop_land"), (world_bake, "raise_land"), (world_bake, "raise_summits"), (world_bake, "carve_rivers"), (world_bake, "carve_coast"),
             (world_bake, "clear_footprint_classes"), (world_bake, "level_hand_rivers"), (world_bake, "stamp_hand_summits"),
             (valleys, "carve_sides"), (horns, "lay_flat"), (course_joins, "join_ends"), (world_bake.arda_rivers, "far_blue"),
             (world_bake.arda_rivers, "paint_hand"))


def picture(rng, mode, size):
    image = Image.new(mode, size)
    count = size[0] * size[1]
    image.putdata([rng.randrange(256) for _ in range(count)] if mode == "L" else [tuple(rng.randrange(256) for _ in mode) for _ in range(count)])
    return image


def made_up(seed, relief=True, stage="land"):
    inputs, height = test_land_lay.made_up(seed)
    rng = random.Random(seed)
    ids = sorted(i for i in inputs.rooms if i in height and i in inputs.body and i not in inputs.left_out and inputs.rooms[i]["z"] == 0)
    size = (inputs.width, inputs.rows)
    arda = {"key": "arda %d" % seed, "grid": test_land_lay.Grid(), "small": Image.new("F", (4, 4)), "ground_mume": picture(rng, "RGB", size),
            "masks": [picture(rng, "L", size) for _ in range(4)], "fit_report": {"warp": {"rooms": 3}, "coast": {"sea": 0.5}}}
    inputs = dataclasses.replace(inputs, grid=arda["grid"], small=snapshots.Pixels(arda["small"]), box=dict(inputs.box, ground_texels_per_room=inputs.texels))
    settings = dict(knowledge.LAYER_DEFAULTS, prior="relief" if relief else "range", relief_land=relief,
                    drops=[{"room": ids[5], "side": "north", "depth": 2.0, "reach": 2}],
                    raises=[{"room": ids[6], "side": "east", "height": 3.0, "reach": 2}])
    at = inputs.rooms[ids[3]]
    middle = (inputs.width // inputs.texels / 2.0, inputs.rows // inputs.texels / 2.0)
    walked = min(ids, key=lambda i: (abs(inputs.rooms[i]["x"] - middle[0]) + abs(inputs.rooms[i]["y"] - middle[1]), i))
    horn = {"id": "horn", "at": [middle[0] + 0.5, middle[1] + 0.5], "height": 90.0, "reach": 3.0, "face_angle": 66.0, "faces": {},
            "aretes": [{"name": name, "ends_on": None,
                        "points": [[middle[0] + 0.5, middle[1] + 0.5, 90.0], [middle[0] + 0.5 + east, middle[1] + 0.5 + north, 60.0],
                                   [middle[0] + 0.5 + 2 * east, middle[1] + 0.5 + 2 * north, None]]}
                       for name, east, north in (("e", 1.2, 0.1), ("nw", -0.8, 1.0), ("sw", -0.7, -1.1))],
            "checks": [{"kind": "slope_over_walk", "room": walked, "side": "nw", "why": "too steep to climb"},
                       {"kind": "land_at_least", "cell": [middle[0] + 1.0, middle[1] + 2.0], "height": 20.0, "why": "a rock face"}]}
    area = {"name": "hills", "mask": set(ids[:12]), "settings": settings,
            "relief": {"frame": {ids[0]: [1.0, 2.0]}, "cues": [{"at": [at["x"] + 1.0, at["y"] + 1.0], "height": 30.0, "kind": "top", "room_id": ids[3]}]}}
    beside = land_digest.LandBeside(
        arda=arda,
        recipe={"heights": {"river_below": 0.4, "seats": [{"room": ids[0], "level_of": ids[1]}], "follow_rooms": 1}, "palette": {"river": "285078"},
                "coast": {"carve": [{"room": ids[2]}]}},
        areas=[area], height=height, area_reports={"plains": {"rooms": 2}, "hills": {"rooms": 5, "raises": "the solve's"}},
        first={ids[0]: 1.5, ids[4]: 2.25}, owner={i: "hills" for i in ids[:12]}, flows=[[ids[0], ids[1]], [ids[1], ids[2]]], flagged=[[ids[1], ids[2]]],
        step=world_bake.land_pieces.step_of(argparse.Namespace(tile_pieces=stage)), falls=[],
        hand_courses=[{"id": "course", "points": [(2.0, 3.0), (9.0, 12.5)], "width": 0.5}],
        hand_summits=[{"id": "summit", "at": (15.0, 15.0), "height": 80.0, "radius": 1.5, "steep": None}], hand_horns=[horn])
    return inputs, beside


def without_areas(inputs, beside):
    return inputs, dataclasses.replace(beside, areas=[])


def with_summits_raised(inputs, beside):
    area = beside.areas[0]
    return inputs, dataclasses.replace(beside, areas=[dict(area, settings=dict(area["settings"], prior="relief", relief_land=False))])


SHAPES = ((True, None), (False, None), (False, with_summits_raised), (True, without_areas))


class Context:
    def __init__(self, inputs, beside, stage="land", trial=False):
        self.land_inputs, self.arda, self.recipe, self.layer, self.height = inputs, beside.arda, beside.recipe, {"surface": beside.areas}, beside.height
        self.solve = {"areas": beside.area_reports, "first": beside.first, "owner": beside.owner, "flows": beside.flows, "flagged": beside.flagged}
        self.args = argparse.Namespace(tile_pieces=stage, story_shifts_only=trial, story_shifts=None, settle=None)
        self.height_report = {"table": [1, 2], "corridor_cells": "the solve's", "rivers": {"flow_exits": 2}, "steps": {"over": 0}}
        self.fit_report, self.started, self.marks, self.land_digest, self.area_reports = beside.arda["fit_report"], time.time(), [], None, None
        self.hand = {"rivers": beside.hand_courses, "summits": beside.hand_summits, "horns": beside.hand_horns}
        for name in land_result.SET:
            setattr(self, name, None)

    def mark(self, name):
        self.marks.append(name)


def shown(value):
    if isinstance(value, Image.Image):
        return ("image", value.mode, value.size, value.tobytes())
    if isinstance(value, np.ndarray):
        return ("array", value.dtype.str, value.shape, value.tobytes())
    if isinstance(value, float):
        return ("float", struct.pack("<d", value))
    if isinstance(value, dict):
        return (type(value).__name__, [(shown(k), shown(v)) for k, v in value.items()])
    if isinstance(value, (list, tuple)):
        return (type(value).__name__, [shown(v) for v in value])
    if isinstance(value, (set, frozenset)):
        return (type(value).__name__, sorted((shown(v) for v in value), key=repr))
    if dataclasses.is_dataclass(value) or isinstance(value, snapshots.Pixels):
        return (type(value).__name__, shown({k: v for k, v in vars(value).items() if k != "access"}))
    if isinstance(value, (test_land_lay.Grid, argparse.Namespace)):
        return type(value).__name__
    return (type(value).__name__, repr(value))


def state(ctx):
    out = {name: shown(getattr(ctx, name)) for name in land_result.SET + ("area_reports", "height_report", "fit_report", "solve", "arda", "marks")}
    out["shared rows"] = [name for name, row in ctx.area_reports.items() if ctx.solve["areas"].get(name) is row]
    out["the report is Arda's"] = ctx.fit_report is ctx.arda["fit_report"]
    out["the classes are Arda's"] = ctx.masks is ctx.arda["masks"] or any(a is b for a in ctx.masks for b in ctx.arda["masks"])
    out["the ground is Arda's"] = ctx.ground_mume is ctx.arda["ground_mume"]
    return out


def rows_of(path):
    store = Store(path)
    try:
        return sorted(store.db.execute("SELECT kind, key, hash, seq, by FROM piece"))
    finally:
        store.close()


class Staged(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.store = os.path.join(folder.name, "pieces.sqlite")
        self.said = []
        self.calls = {}
        stack = contextlib.ExitStack()
        self.addCleanup(stack.close)
        stack.enter_context(mock.patch.dict(os.environ, {"MUME_BAKE_STORE": self.store}))
        stack.enter_context(mock.patch.object(world_bake, "log", self.said.append))
        stack.enter_context(mock.patch.object(land_lay, "log", self.said.append))
        for owner, name in COMPUTING:
            stack.enter_context(mock.patch.object(owner, name, self.counted(name, getattr(owner, name))))
        self.ctx = None
        stack.enter_context(mock.patch.object(world_bake, "read_hand_rivers", lambda: copy.deepcopy(self.ctx.hand["rivers"])))
        stack.enter_context(mock.patch.object(world_bake, "read_hand_summits", lambda: copy.deepcopy(self.ctx.hand["summits"])))
        stack.enter_context(mock.patch.object(horns, "read_hand_horns", lambda: copy.deepcopy(self.ctx.hand["horns"])))

    def counted(self, name, function):
        def call(*args, **kwargs):
            self.calls[name] = self.calls.get(name, 0) + 1
            return function(*args, **kwargs)
        return call

    def stage(self, seed=1, relief=True, stage="land", trial=False, change=None):
        inputs, beside = made_up(seed, relief, stage)
        if change is not None:
            inputs, beside = change(inputs, beside)
        self.ctx = Context(inputs, beside, stage, trial)
        del self.said[:]
        self.calls.clear()
        del story_cache._UNSEEN[:]
        world_bake.land_stage(self.ctx)
        return self.ctx

    def piece(self, kind, key="land", step="land.land.real"):
        store = Store(self.store)
        try:
            with store.tx() as tx:
                return tx.get_bytes("%s.%s" % (step, kind), key)
        finally:
            store.close()

    def put(self, kind, data, key="land", step="land.land.real"):
        store = Store(self.store)
        try:
            with store.tx() as tx:
                if data is None:
                    tx.remove("%s.%s" % (step, kind), key, step)
                else:
                    tx.put_bytes("%s.%s" % (step, kind), key, data, step)
        finally:
            store.close()

    def line(self, text):
        return [line for line in self.said if text in line]

    def test_read_back_leaves_the_context_the_computed_stage_leaves(self):
        for relief, change in SHAPES:
            for seed in (1, 2):
                with self.subTest(relief=relief, change=change, seed=seed):
                    plain = state(self.stage(seed, relief, stage=None, change=change))
                    self.assertEqual(self.calls["coarse_land"], 1)
                    computed = self.stage(seed, relief, change=change)
                    self.assertEqual(self.calls["coarse_land"], 1)
                    self.assertTrue(self.line("the land kept in the store"))
                    read_back = self.stage(seed, relief, change=change)
                    self.assertEqual(self.calls, {})
                    self.assertTrue(self.line("the land read back from the store"))
                    self.assertEqual(state(read_back), state(computed))
                    self.assertEqual(read_back.land_digest, computed.land_digest)
                    self.assertEqual(state(computed), plain)
                    self.assertEqual(read_back.marks, ["land"])

    def test_the_stage_sets_what_the_later_stages_read(self):
        ctx = self.stage()
        self.assertEqual(len(ctx.surface), ctx.land_inputs.width * ctx.land_inputs.rows)
        self.assertEqual({type(value) for value in ctx.surface}, {float})
        self.assertEqual(list(ctx.area_reports), ["plains", "hills"])
        self.assertEqual(list(ctx.area_reports["hills"]), ["rooms", "raises", "drops", "land"])
        self.assertIsNot(ctx.area_reports["hills"]["raises"], "the solve's")
        self.assertIs(ctx.area_reports["hills"], ctx.solve["areas"]["hills"])
        self.assertEqual(list(ctx.height_report)[:4], ["table", "corridor_cells", "rivers", "steps"])
        self.assertIsInstance(ctx.height_report["corridor_cells"], int)
        self.assertIn("on_the_land", ctx.height_report["rivers"])
        self.assertEqual(list(ctx.fit_report["coast"]), ["sea", "carved"])
        self.assertEqual(ctx.classes.tobytes(), Image.merge("RGBA", ctx.masks).tobytes())

    def test_the_stage_leaves_its_inputs_as_it_found_them(self):
        for relief, change in SHAPES:
            inputs, beside = (change or (lambda *records: records))(*made_up(3, relief, stage=None))
            before = shown((inputs, beside))
            world_bake.coarse_land(inputs, beside, None, time.time())
            self.assertEqual(shown((inputs, beside)), before)
            ctx = self.stage(3, relief, change=change)
            for name in ("masks", "ground_mume", "key"):
                self.assertEqual(shown(ctx.arda[name]), shown(beside.arda[name]), name)

    def test_the_computing_leaves_nothing_but_its_result(self):
        for relief, change in SHAPES:
            with self.subTest(relief=relief, change=change):
                inputs, beside = (change or (lambda *records: records))(*made_up(4, relief, stage=None))
                world_bake.coarse_land(inputs, beside, None, time.time())
                environment, (bound, held) = dict(os.environ), modules_state()
                with traced() as left:
                    result = world_bake.coarse_land(inputs, beside, None, time.time())
                self.assertEqual(left, [])
                self.assertEqual(dict(os.environ), environment)
                now_bound, now_held = modules_state()
                self.assertEqual(sorted(key for key in set(bound) | set(now_bound) if bound.get(key) != now_bound.get(key)), [])
                self.assertEqual(sorted(key for key in set(held) | set(now_held) if held.get(key) != now_held.get(key)), [])
                self.assertTrue(result.height_rows["hand_horns"]["horn"]["moved"])

    def test_the_trace_sees_what_a_stage_could_leave(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        target = os.path.join(folder.name, "left")
        before = modules_state()
        with traced() as left:
            with open(target, "w") as handle:
                handle.write("left")
            os.close(os.open(target, os.O_WRONLY | os.O_APPEND))
            with open(target) as handle:
                handle.read()
            os.remove(target)
            world_bake.land_codecs.LEFT_BY_A_TEST = [1]
            self.addCleanup(delattr, world_bake.land_codecs, "LEFT_BY_A_TEST")
            between = modules_state()
            world_bake.land_codecs.LEFT_BY_A_TEST.append(2)
        self.assertEqual(left, [("open", target), ("open", target), ("os.remove", target)])
        self.assertNotEqual(between[0], before[0])
        self.assertNotEqual(modules_state()[1], between[1])

    def test_a_moved_part_computes_again_and_is_named(self):
        self.stage()
        room = sorted(made_up(1)[1].height)[0]

        def higher(inputs, beside):
            return inputs, dataclasses.replace(beside, height=dict(beside.height, **{room: math.nextafter(beside.height[room], math.inf)}))

        def wider(inputs, beside):
            return dataclasses.replace(inputs, follow_share=0.96), beside

        self.stage(change=higher)
        self.assertEqual(self.calls["coarse_land"], 1)
        self.assertEqual(len(self.line("changed since")), 1)
        self.assertTrue(self.line("changed since")[0].endswith(": stage height"), self.line("changed since"))
        self.stage(change=higher)
        self.assertEqual(self.calls, {})
        moved = self.stage(change=wider)
        self.assertEqual(self.calls["coarse_land"], 1)
        self.assertTrue(self.line("changed since")[0].endswith(": record follow_share, stage height"), self.line("changed since"))
        self.assertEqual(state(moved), state(self.stage(change=wider, stage=None)))

    def test_a_read_back_runs_none_of_the_stages_computing(self):
        self.stage()
        ran = dict(self.calls)
        self.assertEqual(sorted(ran), sorted(name for _, name in COMPUTING if name not in ("area_land", "raise_summits")))
        self.stage()
        self.assertEqual(self.calls, {})
        self.assertEqual(story_cache._UNSEEN, ["read the land back"])
        self.stage(relief=False)
        self.assertIn("area_land", self.calls)
        self.assertNotIn("read the land back", story_cache._UNSEEN)
        self.stage(relief=False, change=with_summits_raised)
        self.assertIn("raise_summits", self.calls)
        self.stage(change=without_areas)
        self.assertEqual(self.calls["laid"], 1)
        self.assertNotIn("relief_land_kept", self.calls)
        for relief, change in SHAPES:
            self.stage(relief=relief, change=change)
            self.stage(relief=relief, change=change)
            self.assertEqual(self.calls, {})

    def test_a_damaged_piece_is_a_miss(self):
        whole = state(self.stage())
        kept = self.piece("result")
        head = kept[:len(wrap("0" * 64, b""))]
        body = kept[len(head):]
        key = self.ctx.land_digest["key"]

        def summed(data):
            return hashlib.sha256(data).digest() + data

        flipped = bytearray(kept)
        flipped[len(head) + len(body) // 2] ^= 1
        damaged = {
            "cut in half": kept[:len(kept) // 2], "cut to its head": head, "cut short by a byte": kept[:-1], "empty": b"", "a flipped bit": bytes(flipped),
            "not deflated": head + summed(b"not a deflated pickle"), "not a pickle": head + summed(zlib.compress(b"not a pickle")),
            "another shape": head + summed(zlib.compress(pickle.dumps({"version": land_result.VERSION, "fields": {"surface": [1.0]}, "surface": None}))),
            "another version": head + summed(zlib.compress(pickle.dumps({"version": "land-result-0", "fields": {}, "surface": None}))),
            "another key": wrap("f" * 64, body), "none": None}
        self.assertEqual(wrap(key, body), kept)
        for name, data in damaged.items():
            with self.subTest(damage=name):
                self.put("result", data)
                again = self.stage()
                self.assertEqual(self.calls["coarse_land"], 1)
                self.assertTrue(self.line("no result read back"), self.said)
                self.assertFalse(self.line("the land read back"))
                self.assertEqual(state(again), whole)
                self.assertEqual(self.piece("result"), kept)
                self.stage()
                self.assertEqual(self.calls, {})
        noted = land_result.json.loads(self.piece("inputs"))
        self.assertTrue(noted["relief"])
        notes = {"not JSON": b"{", "not text": b"\xff\xfe", "another shape": b'{"key": 1}', "a list": b"[]", "none": None}
        for part, other in (("key", 1), ("parts", []), ("parts", {"code": 1}), ("relief", "hills"), ("relief", {"hills": 1}), ("relief", {"hills": None})):
            notes["%s as %r" % (part, other)] = land_result.canon(dict(noted, **{part: other}))
        for name, data in notes.items():
            with self.subTest(note=name):
                self.put("inputs", data)
                again = self.stage()
                self.assertEqual(self.calls["coarse_land"], 1)
                self.assertTrue(self.line("nothing kept before"), self.said)
                self.assertEqual(state(again), whole)

    def test_a_result_that_cannot_be_applied_is_not_applied_in_part(self):
        inputs, beside = made_up(1, stage=None)
        result = land_result.unpack(land_result.pack(world_bake.coarse_land(inputs, beside, None, time.time())))
        ctx = Context(inputs, beside)
        del ctx.height_report["rivers"]
        before = shown(vars(ctx))
        with self.assertRaises(KeyError):
            land_result.apply(result, ctx)
        self.assertEqual(shown(vars(ctx)), before)

    def test_the_store_holds_the_same_rows_after_a_read_back(self):
        self.stage()
        area = self.piece(AREA_PIECE, "hills")
        self.assertIsNotNone(area)
        rows = rows_of(self.store)
        self.assertEqual(sorted({kind for kind, _, _, _, _ in rows}), ["land.land.real.area", "land.land.real.inputs", "land.land.real.result"])
        self.stage()
        self.assertEqual(self.calls, {})
        self.assertEqual(rows_of(self.store), rows)
        self.put(AREA_PIECE, wrap("0" * 64, b"another land"), "plains")
        self.stage()
        self.assertEqual(self.calls, {})
        self.assertIsNone(self.piece(AREA_PIECE, "plains"))
        self.assertEqual(self.piece(AREA_PIECE, "hills"), area)
        for gone in (None, wrap("0" * 64, b"another land")):
            self.put(AREA_PIECE, gone, "hills")
            whole = state(self.stage())
            self.assertEqual(self.calls["coarse_land"], 1)
            self.assertTrue(self.line("the relief pieces it stands on are not in the store: hills"), self.said)
            self.assertEqual(self.piece(AREA_PIECE, "hills"), area)
            self.assertEqual(state(self.stage()), whole)
            self.assertEqual(self.calls, {})

    def test_a_read_back_leaves_the_store_as_a_second_computing_would(self):
        folder = os.path.dirname(self.store)
        tables = {}
        for second in ("read back", "computed"):
            os.environ["MUME_BAKE_STORE"] = self.store = os.path.join(folder, second + ".sqlite")
            for trial in (False, True):
                self.stage(trial=trial)
            self.put(AREA_PIECE, wrap("0" * 64, b"another land"), "plains")
            with contextlib.ExitStack() as stack:
                if second == "computed":
                    stack.enter_context(mock.patch.object(land_result, "kept", lambda *arguments: None))
                self.stage()
            self.assertEqual(self.calls.get("coarse_land", 0), 1 if second == "computed" else 0)
            store = Store(self.store)
            self.addCleanup(store.close)
            tables[second] = {table: sorted(store.db.execute("SELECT * FROM %s" % table)) for table in ("piece", "step", "journal", "made", "meta")}
        self.assertTrue(tables["computed"]["journal"])
        self.assertEqual({kind for kind, *_ in tables["computed"]["piece"] if kind.startswith("land.land.trial-a.")},
                         {"land.land.trial-a.%s" % name for name in ("area", "inputs", "result")})
        self.assertEqual(tables["read back"], tables["computed"])

    def test_a_pass_reads_only_its_own_result(self):
        real = state(self.stage())
        self.stage(trial=True)
        self.assertEqual(self.calls["coarse_land"], 1)
        self.assertTrue(self.line("nothing kept before"))
        self.assertEqual(state(self.stage()), real)
        self.assertEqual(self.calls, {})
        self.stage(trial=True)
        self.assertEqual(self.calls, {})
        self.stage(stage=None)
        self.assertEqual(self.calls["coarse_land"], 1)
        self.assertFalse(self.line("the store"))

    def test_the_stage_refuses_a_second_run_on_one_context(self):
        ctx = self.stage()
        with self.assertRaises(ValueError):
            world_bake.land_stage(ctx)


class PackedExactly(unittest.TestCase):
    def result(self, **given):
        rng = random.Random(5)
        fields = dict(
            surface=[0.5, -0.0, 0.0, 1024.25, -3.0], rooms_height={9: 1.1, 2: math.pi, 5: -0.0, 2 ** 40: 5e-324},
            ground_mume=picture(rng, "RGB", (5, 3)), masks=[picture(rng, "L", (5, 3)) for _ in range(4)], classes=picture(rng, "RGBA", (5, 3)),
            far_blue=np.arange(15, dtype=np.uint8).reshape(3, 5), hand_courses=[{"id": "c", "points": [(0.1, 2.0), (3.0, 4.0)], "width": 0.5}],
            hand_summits=[{"id": "s", "at": (1.0, 2.0), "steep": None}], per_room=2,
            areas={"z": {"land": {"box": [1, 2], "rows": [(1, 2, 3)], "summits": {"b": 1, "a": np.float32(0.1)}}}, "a": {"drops": [1.5, 2]}},
            height_rows={"zeta": 1, "alpha": {"offsets": [[0.1, "a room"]], "limit": 1e300}, "mid": True, "none": None},
            on_the_land={"rising": [], "tolerance": 0.3}, coast_carved=[{"room": "1", "to": [1.25, 2.75]}])
        fields.update(given)
        return land_result.LandResult(**fields)

    def test_every_value_comes_back_as_it_was_packed(self):
        arrays = [np.arange(6, dtype=">i4").reshape(2, 3), np.array([True, False]), np.zeros((0, 4), np.float32)]
        for dtype in (np.float16, np.float32, np.float64):
            arrays.append(np.array([1.5, np.nan, -0.0, np.inf], dtype))
        surfaces = {
            "float16 values": [0.5, -0.0, 0.0, 1024.25, -3.0, 65504.0, 5.960464477539063e-08],
            "wider values": [0.1, 1e300, -1e-300, 5e-324, math.pi, math.inf, -math.inf, 65520.0, -0.0],
            "not a number": [0.5, math.nan, struct.unpack("<d", struct.pack("<Q", 0x7ff8dead00000001))[0]],
            "a whole number among them": [0.5, 1, 2.0], "empty": [], "a tuple": (0.5, 1.5), "an array": np.array([0.5, 0.1], np.float32)}
        for name, surface in surfaces.items():
            with self.subTest(surface=name):
                result = self.result(surface=surface, far_blue=arrays)
                packed = land_result.pack(result)
                back = land_result.unpack(packed)
                self.assertEqual(shown(back), shown(result))
                self.assertEqual(land_result.pack(back), packed)

    def test_the_land_is_kept_as_narrow_as_its_values(self):
        narrow = len(land_result.pack(self.result(surface=[float(np.float16(i * 0.37)) for i in range(40000)])))
        wide = len(land_result.pack(self.result(surface=[i * 0.37 for i in range(40000)])))
        self.assertLess(narrow, wide / 2)

    def test_order_is_kept(self):
        back = land_result.unpack(land_result.pack(self.result()))
        self.assertEqual(list(back.rooms_height), [9, 2, 5, 2 ** 40])
        self.assertEqual(list(back.areas), ["z", "a"])
        self.assertEqual(list(back.areas["z"]["land"]["summits"]), ["b", "a"])
        self.assertEqual(list(back.height_rows), ["zeta", "alpha", "mid", "none"])
        self.assertIsInstance(back.areas["z"]["land"]["rows"][0], tuple)
        self.assertIs(type(back.areas["a"]["drops"][1]), int)

    def test_damaged_bytes_are_refused(self):
        packed = land_result.pack(self.result())
        for data in (b"", packed[:10], packed[:-1], packed[1:], packed + b"\0", bytes([packed[0] ^ 1]) + packed[1:]):
            with self.assertRaises(land_result.Damaged):
                land_result.unpack(data)

    def test_every_field_of_the_result_is_written_by_apply(self):
        written = set(land_result.SET) | {"areas", "height_rows", "on_the_land", "coast_carved"}
        self.assertEqual({field.name for field in dataclasses.fields(land_result.LandResult)}, written)
        inputs, beside = made_up(1, stage=None)
        result = self.result()
        ctx = Context(inputs, beside)
        land_result.apply(result, ctx)
        for name in land_result.SET:
            self.assertIs(getattr(ctx, name), getattr(result, name), name)
        self.assertEqual(ctx.area_reports["z"], result.areas["z"])
        self.assertEqual(ctx.area_reports["hills"], {"rooms": 5, "raises": "the solve's"})
        self.assertEqual(ctx.area_reports["a"]["drops"], [1.5, 2])
        self.assertNotIn("a", ctx.solve["areas"])
        self.assertIs(ctx.height_report["rivers"]["on_the_land"], result.on_the_land)
        self.assertEqual(ctx.height_report["alpha"], result.height_rows["alpha"])
        self.assertIs(ctx.fit_report["coast"]["carved"], result.coast_carved)
        without = Context(*made_up(1, stage=None))
        land_result.apply(self.result(coast_carved=None), without)
        self.assertEqual(without.fit_report["coast"], {"sea": 0.5})


if __name__ == "__main__":
    unittest.main()
