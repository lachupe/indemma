"""The land stage (bake/land/land_stage.py): computed in every pass from its record, the solve, Arda and the hand's layers; it sets what the
later stages read, leaves what it read as it found it, gives the same land from the same inputs, and with a store keeps only the relief
areas' land, a pass's own, whose read-back gives the bytes a computing gives."""
import argparse
import copy
import dataclasses
import os
import random
import struct
import subprocess
import sys
import tempfile
import time
import unittest
from typing import Any
from unittest import mock

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(PROJECT, "tools"))

from bake import world_bake  # noqa: E402
from bake.land import land_lay
from bake.land import knowledge
from bake.land import horns
from bake.land import land_stage
from bake.shared import snapshots  # noqa: E402
from bake.land.relief_land import AREA_PIECE  # noqa: E402
from bake.shared.store import Store  # noqa: E402
from bake.land.warp import DEM_LEFT, DEM_TOP  # noqa: E402
from tests import test_land_lay  # noqa: E402

class Grid:
    def __call__(self, x, y):
        return ((DEM_LEFT + (100.25 + x * 7.3) * land_lay.SMALL_METRES) / 1000,
                (DEM_TOP - (200.5 + y * 5.1) * land_lay.SMALL_METRES) / 1000)


SET = ("surface", "rooms_height", "ground_mume", "masks", "classes", "far_blue", "hand_courses", "hand_summits", "per_room")


@dataclasses.dataclass(frozen=True)
class Beside:
    arda: Any
    recipe: Any
    areas: Any
    height: Any
    area_reports: Any
    first: Any
    owner: Any
    flows: Any
    flagged: Any
    step: Any
    falls: Any
    hand_courses: Any
    hand_summits: Any
    hand_horns: Any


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
    arda = {"key": "arda %d" % seed, "grid": Grid(), "small": Image.new("F", (4, 4)), "ground_mume": picture(rng, "RGB", size),
            "masks": [picture(rng, "L", size) for _ in range(4)], "fit_report": {"warp": {"rooms": 3}, "coast": {"sea": 0.5}}}
    inputs = dataclasses.replace(inputs, box=dict(inputs.box, ground_texels_per_room=inputs.texels))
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
    beside = Beside(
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
        self.fit_report, self.started, self.marks, self.area_reports = beside.arda["fit_report"], time.time(), [], None
        self.hand = {"rivers": beside.hand_courses, "summits": beside.hand_summits, "horns": beside.hand_horns}
        for name in SET:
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
    if isinstance(value, (Grid, argparse.Namespace)):
        return type(value).__name__
    return (type(value).__name__, repr(value))


def state(ctx):
    out = {name: shown(getattr(ctx, name)) for name in SET + ("area_reports", "height_report", "fit_report", "solve", "arda", "marks")}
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



class TheLandStage(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.store = os.path.join(folder.name, "pieces.sqlite")
        self.said = []
        self.ctx = None
        for patch in (mock.patch.dict(os.environ, {"MUME_BAKE_STORE": self.store}),
                      mock.patch.object(land_stage, "log", self.said.append), mock.patch.object(land_lay, "log", self.said.append),
                      mock.patch.object(land_stage, "read_hand_rivers", lambda: copy.deepcopy(self.ctx.hand["rivers"])),
                      mock.patch.object(land_stage, "read_hand_summits", lambda: copy.deepcopy(self.ctx.hand["summits"])),
                      mock.patch.object(horns, "read_hand_horns", lambda: copy.deepcopy(self.ctx.hand["horns"]))):
            patch.start()
            self.addCleanup(patch.stop)

    def stage(self, seed=1, relief=True, stage="land", trial=False, change=None):
        inputs, beside = made_up(seed, relief, stage)
        if change is not None:
            inputs, beside = change(inputs, beside)
        self.ctx = Context(inputs, beside, stage, trial)
        del self.said[:]
        land_stage.land_stage(self.ctx)
        return self.ctx

    def kinds(self):
        return sorted({kind for kind, _, _, _, _ in rows_of(self.store) if not kind.endswith(".code")})

    def test_the_same_inputs_give_the_same_land_with_a_store_and_without(self):
        for relief, change in SHAPES:
            for seed in (1, 2):
                with self.subTest(relief=relief, change=change, seed=seed):
                    plain = state(self.stage(seed, relief, stage=None, change=change))
                    self.assertEqual(state(self.stage(seed, relief, stage=None, change=change)), plain)
                    self.assertEqual(state(self.stage(seed, relief, change=change)), plain)
                    self.assertEqual(state(self.stage(seed, relief, change=change)), plain)
                    self.assertEqual(self.ctx.marks, ["land"])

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
        self.assertTrue(ctx.height_report["hand_horns"]["horn"]["moved"])
        self.assertEqual(list(ctx.fit_report["coast"]), ["sea", "carved"])
        self.assertEqual(ctx.classes.tobytes(), Image.merge("RGBA", ctx.masks).tobytes())

    def test_the_stage_leaves_what_it_read_as_it_found_it(self):
        for relief, change in SHAPES:
            with self.subTest(relief=relief, change=change):
                inputs, beside = (change or (lambda *records: records))(*made_up(3, relief, stage=None))
                ctx = self.stage(3, relief, stage=None, change=change)
                self.assertEqual(shown(ctx.land_inputs), shown(inputs))
                self.assertEqual(shown(ctx.hand), shown({"rivers": beside.hand_courses, "summits": beside.hand_summits, "horns": beside.hand_horns}))
                for name in ("masks", "ground_mume", "key", "grid", "small"):
                    self.assertEqual(shown(ctx.arda[name]), shown(beside.arda[name]), name)
                for name, value in (("height", beside.height), ("layer", {"surface": beside.areas}), ("recipe", beside.recipe)):
                    self.assertEqual(shown(getattr(ctx, name)), shown(value), name)
                for name in ("first", "owner", "flows", "flagged"):
                    self.assertEqual(shown(ctx.solve[name]), shown(getattr(beside, name)), name)

    def test_a_store_keeps_the_relief_areas_land_and_nothing_else_of_the_stage(self):
        self.stage()
        self.assertEqual(self.kinds(), ["land.land.real." + AREA_PIECE])
        rows = rows_of(self.store)
        self.assertTrue(self.said[-1].startswith("  pieces of land.land.real: 0 parts read back, 1 made"), self.said[-1])
        self.stage()
        self.assertTrue(self.said[-1].startswith("  pieces of land.land.real: 1 parts read back, 0 made"), self.said[-1])
        self.assertEqual(rows_of(self.store), rows)

    def test_a_pass_keeps_and_reads_only_its_own_pieces(self):
        real = state(self.stage())
        self.stage(trial=True)
        self.assertTrue(self.said[-1].startswith("  pieces of land.land.trial-a: 0 parts read back, 1 made"), self.said[-1])
        self.assertEqual(self.kinds(), ["land.land.real." + AREA_PIECE, "land.land.trial-a." + AREA_PIECE])
        self.assertEqual(state(self.stage()), real)

    def test_no_store_no_pieces(self):
        self.stage(stage=None)
        self.assertFalse(os.path.exists(self.store))
        self.assertFalse([line for line in self.said if "pieces of" in line])

    def test_the_same_land_under_any_hash_seed(self):
        digests = [subprocess.run([sys.executable, "-c", SEED_RUN], cwd=PROJECT, env=dict(os.environ, PYTHONHASHSEED=seed), check=True,
                                  capture_output=True, text=True).stdout for seed in ("1", "2")]
        self.assertEqual(digests[0], digests[1])
        self.assertTrue(digests[0].strip())


SEED_RUN = """
import hashlib, os, sys
sys.path.insert(0, os.getcwd())
from tests import test_land_stage as T
case = T.TheLandStage("test_no_store_no_pieces")
case.setUp()
os.environ.pop("MUME_BAKE_STORE", None)
for relief, change in T.SHAPES[:2]:
    print(hashlib.sha1(repr(T.state(case.stage(1, relief, stage=None, change=change))).encode()).hexdigest())
case.doCleanups()
"""


if __name__ == "__main__":
    unittest.main()
