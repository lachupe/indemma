"""The planes-and-faces tiles' rules (bake/planes/planes_faces.py, tools/planes_faces_stage.py), on made-up inputs (FIX.316):

  - PS-4: a hand course's level in a tile is today's water along it, never the land (its carved bed) outside the tile's window, and
    nothing beyond the tile's reach changes it (the same bytes for any BAKE_JOBS);
  - PS-5: a tile's blend weight eases from 1 on its own cells to 0 over BLEND points round them, and is 0 past them;
  - PS-6: a plate contract() puts back to the bake's middle takes the bake's stand radii with it.

    python3 -m unittest tests.test_planes_tiles
"""
import gzip
import importlib
import itertools
import json
import os
import pickle
import shutil
import sys
import tempfile
import time
import unittest
import uuid
from pathlib import Path
from unittest import mock

import numpy as np

from bake import straight_faces
from bake.edge_land import land_cells_step, side_banks
from bake.layout_rooms import stair_pieces
from bake.people import people_pieces
from bake.planes import planes_faces as pf
from bake.shared import code_ran, map_seed, paths, pool_size, store
from bake.shared.land_samples import load_fine
from bake.shared.world_io import WorldFolder
from bake.surface import constraint_pieces, surface_bake, surface_io
from bake.planes import abrupt_face, face_kinds, land_features, massifs, planes_faces_stage, planes_join, planes_keep, planes_region, side_kinds, word_cliffs


class CourseLevels(unittest.TestCase):
    """A course flowing south (rows 0 -> 199) down column 20, today's water on it at 10.0 the whole way, its bed 1.5 under it; a tile's
    window over rows 100..160."""

    def setUp(self):
        self.pts = np.array([(20.0, float(j)) for j in range(0, 200)])
        self.runs = np.array([(j, 18, 5, 1) for j in range(0, 200)], np.int32)
        self.levels = np.array([0.0, 10.0], np.float32)
        self.fine = np.full((200, 40), 12.0, np.float32)
        self.fine[:, 18:23] = 10.0 - pf.COURSE_DEPTH
        self.win = (100, 160, 0, 40)

    def levels_in(self, fine):
        vals = pf.course_levels(self.pts, self.win, self.runs, self.levels, fine, [], np.full(len(self.pts), np.inf))
        return vals[100:160]

    def test_the_level_is_the_water_not_the_bed_upstream(self):
        self.assertTrue(np.allclose(self.levels_in(self.fine), 10.0), "the window's course at today's water: %s" % self.levels_in(self.fine)[:3])

    def test_nothing_beyond_the_reach_changes_it(self):
        far = self.fine.copy()
        far[0:60, 18:23] = 3.0
        far[0:60, :] = 3.0
        self.assertTrue(np.array_equal(self.levels_in(far), self.levels_in(self.fine)))


class TileBlend(unittest.TestCase):
    def test_the_weight_falls_to_zero_past_blend(self):
        ins = np.zeros((3, 60), bool)
        ins[:, 10:20] = True
        w = pf.tile_blend(ins)[1]
        self.assertTrue((w[10:20] == 1.0).all())
        right = w[20:]
        self.assertTrue((np.diff(right) <= 0).all(), "easing down")
        self.assertTrue((right[pf.BLEND:] == 0.0).all(), "nothing past BLEND points: %s" % right[pf.BLEND:pf.BLEND + 3])
        self.assertTrue((right[:pf.BLEND] > 0.0).all(), "the ease over BLEND points")
        self.assertTrue((w[:10 - pf.BLEND] == 0.0).all())


class Watched(dict):
    """A dict that knows which of its first keys were read."""

    def __init__(self, value):
        super().__init__(value)
        self.names, self.read = set(value), set()

    def __getitem__(self, name):
        self.read.add(name)
        return super().__getitem__(name)

    def get(self, name, default=None):
        self.read.add(name)
        return super().get(name, default)


class TileReport(unittest.TestCase):
    def run_stage(self, root, tick, jobs, keep=None, fixed=None, rooms=None, size=1, prime=None, cells=(1, 2, 1, 1), box=None, paired=None, features=None, extras=None, stated=None):
        root.mkdir()
        map_path = root / "map"
        rooms = rooms or [{"id": "1", "x": 1, "y": 1, "terrain": "FIELD", "f": 12.0, "name": "Field"},
                          {"id": "2", "x": 2, "y": 1, "terrain": "WATER", "f": 9.0, "name": "Pond"}]
        seed_rooms = [map_seed.Room(map_seed.room_key(r["id"], ""), [
            ("id", r["id"]), ("name", r["name"]), ("terrain", r["terrain"]), ("coord", f'{r["x"]} {r["y"]} 0')
        ]) for r in rooms]
        map_seed.write(map_path, map_seed.Seed([("type", "mmapper2xml"), ("version", "1.0.0")], seed_rooms, []))
        statements = root / "statements.json"
        statements.write_text(json.dumps({"statements": stated or []}), encoding="utf-8")
        box = box or {"west": -6, "east": 8, "south": -6, "north": 8}
        inputs = {**surface_bake.synthetic(box, rooms), **(extras or {})}
        inputs_path = root / "inputs.pkl"
        inputs_path.write_bytes(pickle.dumps(inputs))
        logs = []
        scratch = root.parent / (root.name + "-scratch")
        scratch.mkdir(exist_ok=True)
        with mock.patch.object(paths, "scratch", return_value=str(scratch)):
            if prime:
                from bake.shared.store import Store
                from bake.shared.surface_pieces import Pieces
                store = Store(prime)
                try:
                    owner = Pieces(store)
                    surface_bake.build_constraints(inputs, 1, logs.append, pieces=owner)
                    owner.done()
                finally:
                    store.close()
            result = surface_bake.build(inputs, "quick", 1, logs.append)
        result["water"]["document"]["checks"] = {}
        surface = surface_io.write_surface(root, result, box, 2)
        fine = result["fine"]
        rows, cols = fine.shape
        folder = WorldFolder(root)
        classes = {"file": "classes.bin", "width": cols // 4, "height": rows // 4}
        folder.put_raster(classes["file"], np.zeros((rows // 4, cols // 4, 4), dtype=np.uint8), 9)
        meta = {"box": box, "surface": surface, "classes": classes,
                "height": {"file": "height.bin", "texels_per_room": 2, "width": cols // 4, "height": rows // 4},
                "height_fine": {"file": "height_fine.bin", "width": cols, "height": rows, "codec": "zstd"}}
        folder.put_fine(fine, meta)
        folder.dump("world.json", meta)
        folder.dump("heights.json", {"rooms": {r["id"]: {"floor": r["f"], "sides": "FFFF"} for r in rooms}, "fixed": fixed or {}})
        folder.dump("landform_groups.json", {})
        (root / "room_land.json.gz").write_bytes(gzip.compress(b'{"rooms": {}}'))
        (root / "edges.json.gz").write_bytes(gzip.compress(b'{"edges": [], "world": {}}'))
        knobs = {"PF_LAND_FEATURES": "off", "PF_SIDE_FACTS": "off", "PF_MASSIFS": "off",
                 "MUME_BAKE_JOIN_CASE": "", "MUME_BAKE_SNAPSHOT_RUN": ""}
        if features is not None:
            knobs.pop("PF_LAND_FEATURES")
        ticks = itertools.count(time.time(), tick)
        with (mock.patch.dict("os.environ", knobs),
              mock.patch.object(sys, "path", sys.path.copy()),
              mock.patch.object(side_kinds, "stage"),
              mock.patch.object(land_features, "catalogue", return_value=features),
              mock.patch.object(paths, "scratch", return_value=str(scratch)),
              mock.patch.object(time, "time", lambda: next(ticks)),
              mock.patch.object(planes_faces_stage, "bake_jobs", return_value=(jobs, jobs - 1)),
              mock.patch.object(land_cells_step, "run", return_value={}),
              mock.patch.object(side_banks, "run", return_value=0),
              mock.patch.object(people_pieces, "stored_ids", return_value={}),
              mock.patch.object(stair_pieces, "stored_ids", return_value={})):
            planes_faces_stage.run_in(str(root), inputs_path, str(map_path), cells, size, logs.append,
                                       None, str(scratch), statements=str(statements), keep=keep, **({} if paired is None else {"paired": paired}))
        return (root / "planes_faces.json").read_bytes(), logs

    def test_the_written_report_is_equal_when_the_clock_ticks_at_different_rates(self):
        with tempfile.TemporaryDirectory() as root:
            first, first_log = self.run_stage(Path(root) / "first", 1.0, 1)
            second, second_log = self.run_stage(Path(root) / "second", 50.0, 2)
        report = json.loads(first)
        self.assertEqual(report["failed"], [], report["tiles"])
        self.assertEqual(len(report["tiles"]), 2)
        self.assertTrue(report["face_kinds"]["written"])
        self.assertTrue(report["planes"])

        def keys(value):
            if isinstance(value, dict):
                for key, entry in value.items():
                    yield key
                    yield from keys(entry)
            elif isinstance(value, list):
                for entry in value:
                    yield from keys(entry)

        self.assertEqual([key for key in keys(report) if key in {"timing", "timings", "seconds"} or key.endswith("_seconds")], [])
        self.assertEqual(first, second)
        tile = report["tiles"][0]["key"]
        first_tile, = (line for line in first_log if "clock tile " + tile in line)
        second_tile, = (line for line in second_log if "clock tile " + tile in line)
        self.assertIn("step faces", first_tile)
        self.assertIn("step faces", second_tile)
        self.assertNotEqual(first_tile, second_tile)

    def test_a_tile_solved_in_the_stages_process_changes_nothing_of_the_land(self):
        def stood(today):
            return [json.dumps(value) if isinstance(value, dict) else value.tobytes() for value in today]

        def watched(pc, C, key, inputs, descs, today):
            before = stood(today)
            outcome = solve(pc, C, key, inputs, descs, today)
            seen[key] = before, stood(today), today
            return outcome
        seen, solve = {}, planes_region.run
        with tempfile.TemporaryDirectory() as root, mock.patch.object(planes_region, "run", watched):
            report = json.loads(self.run_stage(Path(root) / "one", 1.0, 1)[0])
        self.assertEqual(sorted(seen), [tile["key"] for tile in report["tiles"]])
        self.assertEqual(report["failed"], [])
        for key, (before, after, (fine, water, _levels, runs)) in seen.items():
            self.assertEqual(before, after, key)
            self.assertEqual(json.loads(json.dumps(water)), water, "plain, as the file gives it back")
            for land in (fine, runs):
                with self.assertRaises(ValueError):
                    land[0] = 0

    def test_the_land_under_a_deck_up_a_tree_stays_what_the_deck_was_raised_over(self):
        def walled(pc, *given):
            pc.side_facts["1"] = {"n": {"height": 10.0, "way": "up", "angle": 84.0, "source": "words", "quote": "a cliff"}}
            return solve(pc, *given)

        def opened(world, *given, **named):
            before[name] = np.array(load_fine(world))[cell]
            return stage(world, *given, **named)
        solve, stage, before, after = planes_region.run, planes_faces_stage.run_in, {}, {}
        cell = (slice((8 - 2) * 8, (8 - 2) * 8 + 8), slice(7 * 8, 7 * 8 + 8))
        rooms = [{"id": "1", "x": 1, "y": 1, "terrain": "FIELD", "f": 12.0, "name": "Field"},
                 {"id": "2", "x": 2, "y": 1, "terrain": "FIELD", "f": 15.0, "name": "Knoll"},
                 {"id": "3", "x": 3, "y": 0, "terrain": "WATER", "f": 5.0, "name": "Pond"}]
        for name, fixed in (("free", None), ("deck", {"9": {"floor": 30.0, "kind": "aloft", "rect": [0.5, 1.5, 1.0, 1.0]}})):
            with (tempfile.TemporaryDirectory() as root, mock.patch.object(planes_region, "run", walled),
                  mock.patch.object(planes_faces_stage, "run_in", opened)):
                report = json.loads(self.run_stage(Path(root) / "one", 1.0, 1, fixed=fixed, rooms=rooms)[0])
                after[name] = np.array(load_fine(str(Path(root) / "one")))[cell]
            self.assertEqual(report["failed"], [], report["tiles"])
        self.assertGreater(after["free"].max(), before["free"].max() + 5.0, "the wall stands in a free cell")
        np.testing.assert_array_equal(after["deck"], before["deck"])

    def test_a_stated_rise_beside_a_deck_stands_in_the_rooms_own_cell(self):
        from bake import shape_checks
        from bake.planes import blade_census
        solve, stage = planes_region.run, planes_faces_stage.run_in
        box = {"west": -6, "east": 8, "south": -6, "north": 8}
        deck_cell = (slice((8 - 2) * 8, (8 - 2) * 8 + 8), slice(7 * 8, 7 * 8 + 8))
        own_edge = (slice((8 - 1) * 8, (8 - 1) * 8 + 2), slice(7 * 8 + 2, 7 * 8 + 6))
        own_core = (slice((8 - 1) * 8 + 2, (8 - 1) * 8 + 6), slice(7 * 8 + 2, 7 * 8 + 6))
        rooms = [{"id": "1", "x": 1, "y": 1, "terrain": "FOREST", "f": 12.0, "name": "Woods"},
                 {"id": "2", "x": 2, "y": 1, "terrain": "FOREST", "f": 12.0, "name": "Woods"},
                 {"id": "3", "x": 3, "y": 0, "terrain": "WATER", "f": 5.0, "name": "Pond"}]
        deck = {"9": {"floor": 30.0, "kind": "aloft", "rect": [0.5, 1.5, 1.0, 1.0]}}
        cliff = {"height": 10.0, "way": "up", "angle": 84.0, "source": "rises", "quote": "a high cliff rises"}
        cases = (("stated", deck, cliff), ("plain", deck, None), ("free", None, cliff), ("walked", deck, dict(cliff, walked=True)))
        before, after, reports = {}, {}, {}
        for name, fixed, fact in cases:
            def walled(pc, C, key, inputs, descs, today, fact=fact):
                if fact is not None:
                    pc.side_facts["1"] = {"n": dict(fact)}
                inputs["info"]["1"]["core"] = [7 * 8 + 2, 7 * 8 + 6, (8 - 1) * 8 + 2, (8 - 1) * 8 + 6]
                return solve(pc, C, key, inputs, descs, today)

            def opened(world, *given, name=name, **named):
                before[name] = np.array(load_fine(world))
                return stage(world, *given, **named)

            with (tempfile.TemporaryDirectory() as root, mock.patch.object(planes_region, "run", walled),
                  mock.patch.object(planes_faces_stage, "run_in", opened)):
                reports[name] = json.loads(self.run_stage(Path(root) / "one", 1.0, 1, fixed=fixed, rooms=rooms, size=4)[0])
                after[name] = np.array(load_fine(str(Path(root) / "one")))
            self.assertEqual(reports[name]["failed"], [], reports[name]["tiles"])
            self.assertEqual(len(reports[name]["tiles"]), 1)
        for name in ("stated", "plain", "walked"):
            np.testing.assert_array_equal(after[name][deck_cell], before[name][deck_cell])
        stated_rise = float(after["stated"][own_edge].max() - np.median(after["stated"][own_core]))
        plain_rise = float(after["plain"][own_edge].max() - np.median(after["plain"][own_core]))
        self.assertGreater(stated_rise, 2.5)
        self.assertLess(stated_rise, blade_census.BLADE_DROP)
        self.assertEqual(reports["stated"]["side_facts"]["unmet"], 0)
        self.assertEqual(reports["stated"]["side_facts"]["met"], 1)
        final_stated = reports["stated"]["side_facts_final"]
        self.assertEqual(final_stated["by_pass"]["contract"]["met_final"], 1)
        self.assertEqual(final_stated["by_pass"]["contract"]["lost"], 0)
        self.assertEqual(final_stated["lost"], [])
        self.assertEqual(shape_checks.blade_points(after["stated"], box, cells={(1, 1), (1, 2)}), [])
        self.assertLess(plain_rise, 0.2)
        np.testing.assert_array_equal(after["walked"][own_edge], after["plain"][own_edge])
        self.assertGreater(float(after["free"][deck_cell].max() - before["free"][deck_cell].max()), blade_census.BLADE_DROP + 1.0)

    def test_a_settlements_own_cell_keeps_its_land_beside_a_stated_wall(self):
        solve, stage, before, after, reports = planes_region.run, planes_faces_stage.run_in, {}, {}, {}
        cell = (slice((8 - 2) * 8, (8 - 2) * 8 + 8), slice(7 * 8, 7 * 8 + 8))
        rooms = [{"id": "1", "x": 1, "y": 1, "terrain": "FOREST", "f": 12.0, "name": "Woods"},
                 {"id": "2", "x": 2, "y": 2, "terrain": "FOREST", "f": 12.0, "name": "Woods"},
                 {"id": "3", "x": 3, "y": 0, "terrain": "WATER", "f": 5.0, "name": "Pond"}]
        cliff = {"kind": "cliff", "height": 10.0, "way": "up", "angle": 84.0, "source": "hand/cliff", "quote": "a high cliff rises"}

        def walled(pc, C, key, inputs, descs, today):
            pc.side_facts["1"] = {"n": dict(cliff)}
            inputs["info"]["1"]["core"] = [7 * 8 + 2, 7 * 8 + 6, (8 - 1) * 8 + 2, (8 - 1) * 8 + 6]
            return solve(pc, C, key, inputs, descs, today)

        for icon in ("path", "village", "town"):
            def opened(world, *given, icon=icon, **named):
                before[icon] = np.array(load_fine(world))[cell]
                return stage(world, *given, **named)
            row = {"room": "2", "side": "west", "space": "camp", "main": True, "display": "portal", "icon": icon, "cells": [(1, 2)]}
            with (tempfile.TemporaryDirectory() as root, mock.patch.object(planes_region, "run", walled),
                  mock.patch.object(planes_faces_stage, "run_in", opened)):
                reports[icon] = json.loads(self.run_stage(Path(root) / "one", 1.0, 1, rooms=rooms, size=4, extras={"entrances": [row]})[0])
                after[icon] = np.array(load_fine(str(Path(root) / "one")))[cell]
            self.assertEqual(reports[icon]["failed"], [], reports[icon]["tiles"])
        self.assertGreater(after["path"].max(), before["path"].max() + 5.0, "the wall stands in a cell that is no settlement's")
        for icon in ("village", "town"):
            self.assertLess(after[icon].max(), before[icon].max() + 1.0, icon)
            self.assertEqual((reports[icon]["side_facts"]["met"], reports[icon]["side_facts"]["unmet"]), (1, 0), "the wall stands in its own room's cell")
            self.assertEqual(reports[icon]["side_facts_final"]["by_pass"]["contract"]["met_final"], 1)

    def test_the_join_holds_the_walls_at_the_land_laid_on_them_since_the_tiles(self):
        class Asked(Exception):
            pass

        def walled(*given):
            report, result, timing = solve(*given)
            wall = {"rows": np.array([52, 52], np.int32), "columns": np.array([60, 61], np.int32),
                    "values": np.full(2, -50.0, np.float32), "parts": np.array([abrupt_face.WALL, abrupt_face.LIP], np.int8),
                    "soft": np.zeros(2, bool), "crest": np.zeros(2, bool)}
            return report, dict(result, held_faces=wall), timing

        def laid(states, world, *given):
            report = apply(states, world, *given)
            world.put_fine(np.array(load_fine(world)) + np.float16(3.0), world.load("world.json"))
            return report

        def joined(pf, sb, world, **args):
            fine = np.array(load_fine(world))
            for held in args["held_faces"]:
                walls.append((held["values"].tolist(), fine[held["rows"], held["columns"]].astype(np.float32).tolist()))
            raise Asked

        solve, apply, walls = planes_region.run, massifs.apply, []
        with (tempfile.TemporaryDirectory() as root, mock.patch.object(planes_region, "run", walled),
              mock.patch.object(massifs, "apply", laid), mock.patch.object(planes_join, "join_tiles", joined),
              self.assertRaises(Asked)):
            self.run_stage(Path(root) / "one", 1.0, 1)
        self.assertTrue(walls)
        for values, land in walls:
            self.assertEqual(values, land)

    def touching_stills(self, root):
        rooms = [{"id": "1", "x": 1, "y": 1, "terrain": "FOREST", "f": 12.0, "name": "Woods", "exits": [("east", ["2"], [])]},
                 {"id": "2", "x": 2, "y": 1, "terrain": "FOREST", "f": 12.0, "name": "Woods", "exits": [("west", ["1"], [])]},
                 {"id": "3", "x": 3, "y": 0, "terrain": "WATER", "f": 5.0, "name": "Pond"}]
        row = {"room": "2", "side": "west", "space": "camp", "main": True, "display": "portal", "icon": "village", "cells": [(1, 2)]}
        cores = {"1": [7 * 8, 7 * 8 + 6, 7 * 8, 8 * 8], "2": [7 * 8 + 6, 9 * 8, 7 * 8 + 6, 8 * 8 + 6]}

        def joined(pf, sb, world, *given, **named):
            heights = world.load("heights.json")
            for rid, core in cores.items():
                heights["rooms"][rid].update(core=core, inset=[0, 0, 0, 0])
            world.dump("heights.json", heights)
            return join(pf, sb, world, *given, **named)

        def first(guard):
            stills.setdefault("first", guard.still.copy())
            return pit_keep(guard)

        def second(still, *guards):
            stills["second"] = still.copy()
            return hold_apart(still, *guards)

        join, pit_keep, hold_apart, stills = planes_join.join_tiles, abrupt_face.Guard.pit_keep, planes_join.hold_apart, {}
        with (mock.patch.object(planes_join, "join_tiles", joined), mock.patch.object(abrupt_face.Guard, "pit_keep", first),
              mock.patch.object(planes_join, "hold_apart", second)):
            report = json.loads(self.run_stage(root / "one", 1.0, 1, rooms=rooms, size=4, extras={"entrances": [row]})[0])
        self.assertEqual(report["failed"], [], report["tiles"])
        self.assertEqual(sorted(stills), ["first", "second"])
        return stills, cores, {r["id"]: r for r in rooms}

    def test_no_late_settling_moves_a_doorways_joint(self):
        from bake.edges import doorways
        with tempfile.TemporaryDirectory() as root:
            stills, cores, rooms = self.touching_stills(Path(root))
        joints = doorways.joint_mask(stills["first"].shape, cores, {rid: rooms[rid]["exits"] for rid in cores},
                                     {rid: (rooms[rid]["x"] - 0.5, rooms[rid]["y"] - 0.5, 1.0, 1.0) for rid in cores})
        self.assertTrue(joints.any())
        for name, still in stills.items():
            self.assertTrue(still[joints].all(), name)

    def test_no_late_settling_moves_a_settlements_own_cell(self):
        with tempfile.TemporaryDirectory() as root:
            stills = self.touching_stills(Path(root))[0]
        for name, still in stills.items():
            self.assertTrue(still[(8 - 2) * 8:(8 - 2) * 8 + 8, 7 * 8:7 * 8 + 8].all(), name)

    def camp_stage(self, root):
        rooms = [{"id": "1", "x": 1, "y": 1, "terrain": "FOREST", "f": 12.0, "name": "Woods"},
                 {"id": "2", "x": 2, "y": 2, "terrain": "FOREST", "f": 12.0, "name": "Woods"},
                 {"id": "3", "x": 3, "y": 0, "terrain": "WATER", "f": 5.0, "name": "Pond"}]
        row = {"room": "2", "side": "west", "space": "camp", "main": True, "display": "portal", "icon": "village", "cells": [(1, 2)]}
        report = json.loads(self.run_stage(Path(root) / "one", 1.0, 1, rooms=rooms, size=4, extras={"entrances": [row]})[0])
        self.assertEqual(report["failed"], [], report["tiles"])

    def test_the_stage_hands_the_word_cliffs_the_settlements_own_cells(self):
        def asked(side_facts, *given, **named):
            side_facts["1"] = {"n": {"kind": "cliff", "height": 10.0, "way": "up", "angle": 84.0, "source": "hand/cliff", "quote": "a high cliff rises"}}
            made = candidates(side_facts, *given, **named)
            sides.extend(made)
            return made
        candidates, sides = word_cliffs.candidates, []
        with tempfile.TemporaryDirectory() as root, mock.patch.object(word_cliffs, "candidates", asked):
            self.camp_stage(root)
        self.assertEqual([bool(side.settled.any()) for side in sides], [True])

    def test_the_join_holds_the_settlements_own_cells_against_the_wandering_faces(self):
        def asked(*given, **named):
            holds.append(named["hold"][(8 - 2) * 8:(8 - 2) * 8 + 8, 7 * 8:7 * 8 + 8].copy())
            return wander_off(*given, **named)
        wander_off, holds = straight_faces.wander_off, []
        with tempfile.TemporaryDirectory() as root, mock.patch.object(straight_faces, "wander_off", asked):
            self.camp_stage(root)
        self.assertTrue(holds)
        for hold in holds:
            self.assertTrue(hold.all())

    def test_a_wide_side_partly_along_a_deck_gets_the_capped_form_as_a_whole(self):
        from bake import shape_checks
        from bake.planes import blade_census
        solve, stage = planes_region.run, planes_faces_stage.run_in
        box = {"west": -6, "east": 8, "south": -6, "north": 8}
        deck_cell = (slice((8 - 2) * 8, (8 - 2) * 8 + 8), slice(7 * 8, 7 * 8 + 8))
        free_beyond = (slice((8 - 2) * 8, (8 - 2) * 8 + 8), slice(8 * 8, 8 * 8 + 8))
        own_edge = (slice((8 - 1) * 8, (8 - 1) * 8 + 2), slice(7 * 8 + 2, 8 * 8 + 6))
        own_core = (slice((8 - 1) * 8 + 2, (8 - 1) * 8 + 6), slice(7 * 8 + 2, 8 * 8 + 6))
        rooms = [{"id": "1", "x": 1, "y": 1, "terrain": "FOREST", "f": 12.0, "name": "Woods"},
                 {"id": "3", "x": 3, "y": 0, "terrain": "WATER", "f": 5.0, "name": "Pond"}]
        deck = {"9": {"floor": 30.0, "kind": "aloft", "rect": [0.5, 1.5, 1.0, 1.0]}}
        cliff = {"height": 10.0, "way": "up", "angle": 84.0, "source": "rises", "quote": "a high cliff rises"}
        before, after = {}, {}

        def walled(pc, C, key, inputs, descs, today):
            pc.side_facts["1"] = {"n": dict(cliff)}
            C.rooms["1"]["rect"] = (0.5, 0.5, 2.0, 1.0)
            C.rooms["1"]["cx"] = 1.5
            inputs["info"]["1"]["core"] = [7 * 8 + 2, 8 * 8 + 6, (8 - 1) * 8 + 2, (8 - 1) * 8 + 6]
            return solve(pc, C, key, inputs, descs, today)

        def opened(world, *given, **named):
            before["wide"] = np.array(load_fine(world))
            return stage(world, *given, **named)

        with (tempfile.TemporaryDirectory() as root, mock.patch.object(planes_region, "run", walled),
              mock.patch.object(planes_faces_stage, "run_in", opened)):
            report = json.loads(self.run_stage(Path(root) / "one", 1.0, 1, fixed=deck, rooms=rooms, size=4)[0])
            after["wide"] = np.array(load_fine(str(Path(root) / "one")))
        self.assertEqual(report["failed"], [], report["tiles"])
        np.testing.assert_array_equal(after["wide"][deck_cell], before["wide"][deck_cell])
        rise = float(after["wide"][own_edge].max() - np.median(after["wide"][own_core]))
        self.assertGreater(rise, 2.5)
        self.assertLess(rise, blade_census.BLADE_DROP)
        self.assertEqual(report["side_facts"]["unmet"], 0)
        self.assertEqual(report["side_facts_final"]["by_pass"]["contract"]["met_final"], 1)
        self.assertEqual(report["side_facts_final"]["by_pass"]["contract"]["lost"], 0)
        self.assertEqual(report["side_facts_final"]["lost"], [])
        self.assertEqual(shape_checks.blade_points(after["wide"], box, cells={(1, 1), (2, 1), (1, 2), (2, 2)}), [])
        self.assertLess(float(after["wide"][free_beyond].max() - np.median(after["wide"][own_core])), blade_census.BLADE_DROP)

    def test_the_rooms_the_surface_stage_hands_over_fit_the_features_without_the_constraints_built_again(self):
        def features():
            wall = {"height": 6.0, "way": "up", "angle": 80.0, "source": "words", "quote": "a wall", "land_feature": "wall"}
            return {"walls": {"1": {"n": dict(wall), "e": dict(wall)}, "9": {"n": dict(wall)}}, "shapes": {}, "report": {"candidates_used": 0}}
        rooms = [{"id": "1", "x": 1, "y": 1, "terrain": "FIELD", "f": 12.0, "name": "Field"},
                 {"id": "2", "x": 2, "y": 1, "terrain": "WATER", "f": 9.0, "name": "Pond", "exits": [("west", ["1"], ["EXIT"])]},
                 {"id": "9", "x": 5, "y": 5, "terrain": "FIELD", "f": 12.5, "name": "Bridge"}]
        paired = json.loads(json.dumps(({i: {"rect": [r["x"] - 0.5, r["y"] - 0.5, 1.0, 1.0], "exits": r.get("exits") or []}
                                         for r in rooms for i in [r["id"]]}, ["9"])))
        with tempfile.TemporaryDirectory() as root, mock.patch.object(land_features, "stage_rooms", side_effect=AssertionError("built again")):
            report = json.loads(self.run_stage(Path(root) / "one", 1.0, 1, rooms=rooms, paired=paired, features=features())[0])
        self.assertEqual(report["failed"], [], report["tiles"])
        self.assertEqual(report["land_features"]["fit_to_bake"], {"walls meeting another room's walked side (dropped)": 1, "walls on a bridge deck (dropped)": 1})
        self.assertEqual(report["land_features"]["walls_kept"], 1)

    def test_the_passes_after_the_tiles_are_read_back_where_nothing_moved_and_run_again_where_a_room_did(self):
        def stage(floor):
            shutil.rmtree(world, ignore_errors=True)
            calls.clear()
            rooms = [{"id": "1", "x": 1, "y": 1, "terrain": "FIELD", "f": floor, "name": "Field"},
                     {"id": "2", "x": 2, "y": 1, "terrain": "WATER", "f": 9.0, "name": "Pond"}]
            report, _logs = self.run_stage(world, 1.0, 1, rooms=rooms, keep={"store": "planes.land"})
            names = sorted(entry.name for entry in world.iterdir() if entry.is_file() and entry.name != "map")
            return report, {name: (world / name).read_bytes() for name in names}, sorted(calls)

        def counted(name, call):
            def counting(*given, **named):
                calls.append(name)
                return call(*given, **named)
            return counting
        calls = []
        with tempfile.TemporaryDirectory() as root:
            world = Path(root) / "world"
            env = {store.ENV: str(Path(root) / "store" / "pieces.sqlite"), "SCRATCH": str(Path(root) / "scratch"), "MUME_BAKE_CALL_CACHE": ""}
            with (mock.patch.dict(os.environ, env), mock.patch.object(planes_join, "join_tiles", counted("join", planes_join.join_tiles)),
                  mock.patch.object(face_kinds, "run", counted("face_kinds", face_kinds.run))):
                first, again, other, back = stage(12.0), stage(12.0), stage(14.0), stage(12.0)
        self.assertEqual([made[2] for made in (first, again, other, back)], [["face_kinds", "join"], [], ["face_kinds", "join"], ["face_kinds", "join"]])
        self.assertTrue({"doors.hold", "side_land.apply", "mouth_land", "wade.walked_beds", "mouth_land.finish"} <= set(json.loads(first[0])["joined"]["spikes_added"]))
        self.assertEqual(again[:2], first[:2])
        self.assertEqual(back[:2], first[:2])
        self.assertNotEqual(other[1]["height_fine.bin"], first[1]["height_fine.bin"])

    def outcomes(self, root, jobs, prime=None):
        kept = root / "outcomes"
        kept.mkdir(parents=True)

        def handed(kept_, k, seen, result, block):
            (kept / ("%d.result" % k)).write_bytes(result)
            (kept / ("%d.block" % k)).write_bytes(block)
            take(kept_, k, seen, result, block)
        take = planes_keep.NoKeep.take
        with mock.patch.object(planes_keep.NoKeep, "take", handed):
            self.run_stage(root / "world", 1.0, jobs, prime=prime)
        return {path.name: path.read_bytes() for path in sorted(kept.iterdir())}

    def test_equal_solves_are_equal_bytes_for_any_number_of_workers(self):
        with tempfile.TemporaryDirectory() as root:
            one, two, nine = (self.outcomes(Path(root) / str(jobs), jobs) for jobs in (1, 2, 9))
        self.assertEqual(sorted(one), ["0.block", "0.result", "1.block", "1.result"])
        self.assertEqual(two, one)
        self.assertEqual(nine, one)

    def test_fresh_windows_solved_directly_and_ahead_match_the_full_surface(self):
        def full(inputs, cells, whole, pieces):
            local = pf.sub_inputs(inputs, cells, pf.MARGIN + pf.SUB_EXTRA)
            with mock.patch.dict(planes_keep.TILE_READS, {"in.summits": planes_keep.WHOLE}):
                return surface_bake.build_constraints(local, 1, lambda m: None, whole=whole)

        launch = planes_faces_stage.WindowsAhead

        def ready(*args, **kwargs):
            self.assertIsNotNone(kwargs["pieces"])
            ahead = launch(*args, **kwargs)
            ahead.launcher.join()
            self.assertEqual(ahead.launcher.exitcode, 0)
            for k in range(len(ahead.tiles)):
                self.assertTrue((Path(ahead.folder) / ("window-%03d.pkl" % k)).is_file())
            return ahead

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            store = str(root / "constraints.sqlite")
            with mock.patch.object(planes_faces_stage, "build_window", full):
                expected = self.outcomes(root / "full", 1)
            self.assertEqual(sorted(expected), ["0.block", "0.result", "1.block", "1.result"])
            with mock.patch.dict(os.environ, {constraint_pieces.ENV: store}):
                self.assertEqual(self.outcomes(root / "direct", 1, prime=store), expected)
                with mock.patch.object(planes_faces_stage, "WindowsAhead", ready):
                    self.assertEqual(self.outcomes(root / "ahead", 2), expected)

    def test_a_second_stage_with_nothing_changed_solves_and_lays_nothing(self):
        with tempfile.TemporaryDirectory() as root:
            for jobs in (1, 2):
                store = Path(root) / ("%d.sqlite" % jobs)
                with (mock.patch.dict("os.environ", {paths.STORE_ENV: str(store)}),
                      mock.patch.object(constraint_pieces, "window_pieces", return_value=None) as preload):
                    (first, first_log), (second, second_log) = (self.run_stage(Path(root) / ("%s-%d" % (name, jobs)), 1.0, jobs, {"store": "planes.land"})
                                                               for name in ("first", "second"))
                preload.assert_called_once_with()
                self.assertIn("planes and faces: 2 tiles laid here, 2 of them solved, 0 kept blocks pasted, 0 failed", first_log)
                self.assertIn("planes and faces: 0 tiles laid here, 0 of them solved, 2 kept blocks pasted, 0 failed", second_log)
                self.assertEqual(json.loads(second)["tiles"], json.loads(first)["tiles"])
                for name in ("height_fine.bin", "cuts.bin", "classes.bin", "rock.bin", "water.bin", "water.json", "heights.json", "surface.json"):
                    self.assertEqual(*((Path(root) / ("%s-%d" % (run, jobs)) / name).read_bytes() for run in ("second", "first")), name)

    def test_a_result_holds_nothing_that_nobody_reads(self):
        def watched(res):
            water = Watched(res["game"]["water"])
            game = Watched(dict(res["game"], water=water))
            return Watched(dict(res, game=game)), game, water

        def solved(pc, C, key, *given):
            rep, res, timing = solve(pc, C, key, *given)
            laid[int(key[1:])] = watched(res)
            return rep, laid[int(key[1:])][0], timing

        def outcome(kept, k):
            rep, res = read_back(kept, k)
            after[k] = watched(res)
            return rep, after[k][0]
        laid, after, solve, read_back = {}, {}, planes_region.run, planes_keep.NoKeep.outcome
        with (tempfile.TemporaryDirectory() as root, mock.patch.object(planes_region, "run", solved), mock.patch.object(planes_keep.NoKeep, "outcome", outcome)):
            report = json.loads(self.run_stage(Path(root) / "one", 1.0, 1)[0])
        self.assertEqual(report["failed"], [])
        self.assertEqual((sorted(laid), sorted(after)), ([0, 1], [0, 1]))
        for k, parts in after.items():
            j0, j1, i0, i1 = parts[0]["win"]
            state = massifs.State()
            state.win, state.planes, state.info = parts[0]["win"], {}, {}
            state.owner = np.full((j1 - j0, i1 - i0), "", object)
            state.keep, state.door, state.wet, state.seen = (np.zeros((j1 - j0, i1 - i0), bool) for _ in range(4))
            massifs.stash([state], parts[0])
            self.assertTrue(state.info)
            self.assertEqual([sorted(part.names - part.read - before.read) for part, before in zip(parts, laid[k], strict=True)], [[], [], []])

    def code_of(self, root, jobs):
        with code_ran.step("planes_tiles_%d" % jobs) as run:
            self.run_stage(root, 1.0, jobs)
        return set(run.code())

    def test_two_jobs_record_the_code_one_process_records(self):
        with tempfile.TemporaryDirectory() as root:
            one = self.code_of(Path(root) / "one", 1)
            two = self.code_of(Path(root) / "two", 2)
        self.assertIn("bake/planes/blade_census.py", one)
        self.assertIn("bake/planes/planes_context.py", one)
        self.assertEqual(sorted(one - two), [])
        self.assertLessEqual(two - one, {"bake/shared/dirty.py"})


class TileCode(unittest.TestCase):
    """A forked tile and a window made ahead hand up the modules they only read a value of (code_ran.settle())."""

    def setUp(self):
        made = tempfile.TemporaryDirectory()
        self.addCleanup(made.cleanup)
        self.root = Path(made.name).resolve()
        self.names = ["tilecode_%s_%s" % (part, uuid.uuid4().hex[:8]) for part in ("values", "tile")]
        values, tile = self.names
        (self.root / (values + ".py")).write_text("LIMIT = 4\n")
        (self.root / (tile + ".py")).write_text("import %s\n\n\ndef solve(k):\n    return 'solved', k * %s.LIMIT, None, None, {}\n" % (values, values))
        sys.path.insert(0, str(self.root))
        self.addCleanup(self.drop)
        self.tile = importlib.import_module(tile)
        scratch = mock.patch.dict("os.environ", {"SCRATCH": str(self.root / "scratch")})
        scratch.start()
        self.addCleanup(scratch.stop)
        self.files = sorted(name + ".py" for name in self.names)

    def drop(self):
        sys.path.remove(str(self.root))
        for name in self.names:
            sys.modules.pop(name, None)

    def test_a_tile_solved_in_its_own_process(self):
        done = {}
        tiles = [((0, 7, 0, 7), 1), ((400, 407, 400, 407), 1)]
        with code_ran.step("tiles", str(self.root)) as run:
            planes_faces_stage.tiles_side_by_side(tiles, 2, lambda k: False, self.tile.solve, lambda k, outcome, *_: done.update({k: outcome[1]}), 8)
        self.assertEqual(done, {0: 0, 1: 4})
        self.assertEqual(sorted(run.code()), self.files)

    def windows(self):
        folder = self.root / "windows"
        folder.mkdir()
        with (mock.patch.object(planes_faces_stage, "build_window", side_effect=lambda inputs, cells, whole, pieces: self.tile.solve(1)),
              mock.patch.object(surface_bake, "window_state", lambda window: window[1]),
              mock.patch.object(pool_size, "worker_peak_mb", return_value=321),
              code_ran.step("windows", str(self.root)) as run):
            ahead = planes_faces_stage.WindowsAhead(None, [((0, 7, 0, 7), 1)], 1, str(folder), None)
            ahead.launcher.join()
            self.peak = ahead.close(True)
        return run, sorted(path.name for path in folder.glob("*.pkl"))

    def test_tiles_and_windows_share_the_memory_that_is_there(self):
        charge = pool_size.FLOOR_MB["planes_tiles"]
        for fit, expected in ((1, (1, 0)), (2, (2, 0)), (3, (2, 1)), (6, (4, 2)), (11, (8, 3)), (60, (12, 7))):
            with (mock.patch.object(pool_size, "mem_available_mb", return_value=pool_size.RESERVE_MB + fit * charge + 10),
                  mock.patch.object(pool_size, "owed_mb", return_value=0), mock.patch.object(pool_size, "jobs", return_value=12),
                  mock.patch.dict(os.environ, {pool_size.RECORD_ENV: "", pool_size.ENV: ""})):
                self.assertEqual(planes_faces_stage.bake_jobs(), expected, fit)
        with mock.patch.dict(os.environ, {pool_size.ENV: "4"}):
            self.assertEqual(planes_faces_stage.bake_jobs(), (4, 3))

    def test_no_window_is_made_for_a_tile_that_started_or_once_the_tiles_are_done(self):
        for mark, expected in ((planes_faces_stage.STARTED_FILE % 0, ["window-001.pkl"]), (planes_faces_stage.ENDED_FILE, [])):
            with (tempfile.TemporaryDirectory(dir=self.root) as folder,
                  mock.patch.object(planes_faces_stage, "build_window", side_effect=lambda inputs, cells, whole, pieces: self.tile.solve(1)),
                  mock.patch.object(surface_bake, "window_state", lambda window: window[1]),
                  code_ran.step("windows", str(self.root))):
                planes_faces_stage._mark(folder, mark)
                ahead = planes_faces_stage.WindowsAhead(None, [((0, 7, 0, 7), 1), ((8, 15, 0, 7), 1)], 1, folder, None)
                ahead.launcher.join()
                self.assertEqual(sorted(name for name in os.listdir(folder) if name.endswith(".pkl")), expected)
                self.assertEqual(ahead.launcher.exitcode, 0)

    def test_a_window_made_ahead(self):
        run, made = self.windows()
        self.assertEqual(self.peak, 321)
        self.assertEqual(made, ["window-000.pkl"])
        self.assertEqual(sorted(run.code()), self.files)

    def test_a_window_whose_code_is_not_handed_up_is_left_to_the_tile(self):
        with mock.patch.object(code_ran, "settle", side_effect=OSError("no spool")):
            _run, made = self.windows()
        self.assertEqual(made, [])


if __name__ == "__main__":
    unittest.main()
