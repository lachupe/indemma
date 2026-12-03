"""ADR 0240: the land is baked once. The planes stage ends the land (`--until planes`: no notch, no paint, no side pieces); the finish stage
cuts the ledges' notch into it (bake/ledge_notch.py, the notch's one owner) and then runs what reads the land as shipped, stopping the
release on the side checks. The notch only lowers, under the lanes, never a held point nor the water."""
import json
import os
import subprocess
import sys
import tempfile
import unittest
from types import SimpleNamespace
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, os.path.join(ROOT, "bake"))
import recipe  # noqa: E402
import world_bake  # noqa: E402
from bake import ledge_notch  # noqa: E402
from bake.grid import FINE  # noqa: E402

MAP = "/nowhere/map.xml"
BOX = {"west": 0, "east": 9, "south": 0, "north": 9}
# a ledge up a face that rises to the north (z falls): the foot south of the top, two lanes between
COURSE = [[72.0, 30.0, -70.0], [70.0, 31.0, -76.0], [78.0, 32.5, -76.0], [86.0, 34.0, -76.0], [84.0, 36.0, -84.0]]


def context():
    args = SimpleNamespace(planes_faces="off", map=MAP, out="/nowhere/out", edges="/nowhere/edges.json.gz", ways=None, ledges=None)
    return SimpleNamespace(args=args, planes_dump="/dump", fine_extra={"surface": True}, rooms={}, spaces={}, solve={})


class Stages(unittest.TestCase):
    def run_stage(self, stage, side=None):
        with mock.patch.object(world_bake.os.path, "exists", return_value=True), \
                mock.patch.object(world_bake, "paint_after_planes") as paint, \
                mock.patch.object(world_bake, "vertical_ways_after_planes"), \
                mock.patch.object(world_bake.ledge_notch, "cut") as cut, \
                mock.patch.object(world_bake.side_pieces, "after_planes", side or mock.Mock()) as sides, \
                mock.patch.object(world_bake.cave_shell, "in_bake"), mock.patch.object(world_bake.cave_shell, "start"), mock.patch.object(world_bake.cave_shell, "stop"), \
                mock.patch.object(world_bake.stage_clocks, "cover_map") as cover, \
                mock.patch.object(world_bake, "log"), \
                mock.patch("bake.sites.write"), mock.patch("bake.room_floors.write"), mock.patch("bake.play_zones.write"):
            order = mock.Mock()
            order.attach_mock(cut, "cut")
            order.attach_mock(paint, "paint")
            stage(context())
        return cut, paint, sides, cover, [call[0] for call in order.mock_calls]

    def test_the_planes_stage_ends_the_land_and_dresses_nothing(self):
        cut, paint, sides, cover, _ = self.run_stage(world_bake.planes_stage)
        for part in (cut, paint, sides, cover):
            part.assert_not_called()

    def test_the_finish_stage_cuts_the_notch_before_anything_reads_the_land(self):
        cut, paint, sides, cover, order = self.run_stage(world_bake.finish_stage)
        for part in (cut, paint, sides, cover):
            part.assert_called_once()
        self.assertEqual(order, ["cut", "paint"])

    def test_the_finish_stage_stops_the_release_on_the_side_checks(self):
        failing = mock.Mock(side_effect=SystemExit("side pieces: 1 rule failures (T0/T1/T3/T7/T8/T9), 0 in frames"))
        with self.assertRaises(SystemExit):
            self.run_stage(world_bake.finish_stage, failing)

    def test_the_finish_stage_is_the_last_and_the_planes_stage_before_it(self):
        self.assertEqual(world_bake.STAGES[-2:], (world_bake.planes_stage, world_bake.finish_stage))


class Recipe(unittest.TestCase):
    def dry(self):
        done = subprocess.run(["bash", os.path.join(ROOT, "bake/release.sh"), "--dry-run", "--no-found", "--no-push", "--map=" + MAP],
                              cwd=ROOT, capture_output=True, text=True, check=True)
        runs, number = {}, None
        for line in done.stdout.splitlines():
            if line.startswith("["):
                number = int(line[1:line.index("]")])
            elif line.startswith("    nice -n") and "world_bake.py" in line:
                runs.setdefault(number, []).append(line.split())
        return runs

    def test_the_land_is_baked_once(self):
        """One run goes through the stages before the finish stage; the other starts at the finish stage on that run's land: no stage twice."""
        runs = self.dry()
        bakes = [words for number in sorted(runs) for words in runs[number] if "--manifest-only" not in words and "--verify" not in words]
        self.assertEqual(len(bakes), 2)
        land, finish = bakes
        self.assertEqual(land[land.index("--until") + 1], "planes")
        self.assertNotIn("--from-stage", land)
        self.assertNotIn("--ledges", land)
        self.assertEqual(finish[finish.index("--from-stage") + 1], "finish")
        self.assertEqual(finish[finish.index("--land") + 1], land[land.index("--out") + 1])
        self.assertIn("--ledges", finish)
        self.assertNotIn("--until", finish)

    def test_no_other_tier_stops_before_the_finish_stage(self):
        common = dict(arda="/a", settle="/s", census="/c")
        for tier in ("release-finish", "baseline-full", "baseline-fast", "quick"):
            self.assertNotIn("--until", recipe.command(tier, MAP, "/o", ledges="/l", snapshot_run="/r", workers=1, dump="/d", readings="/r", **common))


def world(folder, fine, plates=None, cores=None):
    """A made-up world folder holding `fine` (float16 rows x columns) as the planes stage would leave it."""
    from bake.fineio import encode_fine
    from bake.world_io import WorldFolder
    meta = {"box": BOX, "height_fine": {"file": "height_fine.bin", "codec": "zstd", "width": fine.shape[1], "height": fine.shape[0]},
            "height": {"file": "height.bin", "texels_per_room": 2, "width": fine.shape[1] * 2 // FINE, "height": fine.shape[0] * 2 // FINE}}
    with open(os.path.join(folder, "heights.json"), "w") as handle:
        json.dump({"rooms": {str(k): {"core": c} for k, c in enumerate(cores or [])}}, handle)
    with open(os.path.join(folder, "surface.json"), "w") as handle:
        json.dump({"plates": plates or {}}, handle)
    held = WorldFolder(folder, held=True)
    held.put_fine(fine, meta)
    held.dump("world.json", meta)
    held.flush()
    with open(os.path.join(folder, "world.json")) as handle:
        codec = json.load(handle)["height_fine"]
    return codec


def slope():
    """Land rising to the north by 1 a unit, 30 at z = -70 (the course's foot)."""
    rows = columns = (BOX["north"] - BOX["south"] + 1) * FINE
    from bake.surface_math import north_units
    north = north_units(BOX, np.arange(rows))[:, None]
    return np.repeat(30.0 + (north - 70.0), columns, axis=1).astype(np.float32)


def planner_file(folder, whole=True):
    path = os.path.join(folder, "planned.json")
    with open(path, "w") as handle:
        json.dump({"ledges": [{"rooms": ["1", "2"], "course": COURSE, "whole": whole}]}, handle)
    return path


class Notch(unittest.TestCase):
    def test_it_only_lowers_and_only_under_the_lanes(self):
        land = slope()
        before = land.copy()
        cut = ledge_notch.lower(BOX, land, [{"course": COURSE}], None)
        self.assertGreater(int(cut.sum()), 0)
        self.assertTrue(np.all(land <= before))
        self.assertTrue(np.array_equal(land[~cut], before[~cut]))
        rows, columns = np.nonzero(cut)
        reach = (ledge_notch.NOTCH_FLAT + ledge_notch.NOTCH_BACK + ledge_notch.NOTCH_SIDE) / 16.0 * FINE + 1
        lanes = np.array(COURSE[1:-1])
        i = (lanes[:, 0] / 16.0 - (BOX["west"] - 0.5)) * FINE - 0.5
        j = ((BOX["north"] + 0.5) + lanes[:, 2] / 16.0) * FINE - 0.5
        self.assertTrue(np.all((columns >= i.min() - reach) & (columns <= i.max() + reach) & (rows >= j.min() - reach) & (rows <= j.max() + reach)))

    def test_a_held_point_and_the_water_are_never_lowered(self):
        free = slope()
        cut = ledge_notch.lower(BOX, free, [{"course": COURSE}], None)
        rows, columns = np.nonzero(cut)
        held = np.zeros(cut.shape, bool)
        held[rows[0], columns[0]] = True
        wet = np.zeros(cut.shape, bool)
        wet[rows[-1], columns[-1]] = True
        land = slope()
        again = ledge_notch.lower(BOX, land, [{"course": COURSE}], held, wet)
        self.assertFalse(again[rows[0], columns[0]] or again[rows[-1], columns[-1]])
        self.assertEqual(land[rows[0], columns[0]], slope()[rows[0], columns[0]])
        self.assertEqual(int(again.sum()), int(cut.sum()) - 2)

    def test_cut_notches_the_folder_ships_the_courses_and_keeps_the_grid_and_its_record_one(self):
        from bake.fine import derived_coarse
        from bake.world_io import WorldFolder, read_coarse, read_fine_grid
        with tempfile.TemporaryDirectory() as folder:
            world(folder, slope().astype(np.float16))
            report = ledge_notch.cut(folder, planner_file(folder), lambda line: None)
            self.assertEqual(report["ledges"], 1)
            self.assertGreater(report["points"], 0)
            made = WorldFolder(folder)
            meta = made.load("world.json")
            fine = read_fine_grid(made, meta)
            self.assertLess(float(fine.astype(np.float32).sum()), float(slope().astype(np.float16).astype(np.float32).sum()))
            self.assertEqual(meta["ledges"]["count"], 1)
            self.assertEqual(meta["ledges"]["planned"], 1)
            self.assertEqual(len(made.load("ledges.json")["ledges"]), 1)
            # the grid's record follows the grid (WorldFolder.put_fine(): height.bin derived, world.json's sum)
            self.assertTrue(np.array_equal(read_coarse(made, meta), derived_coarse(fine, 2)))
            import hashlib
            self.assertEqual(meta["height_fine"]["sha256"], hashlib.sha256(made.read_bytes("height_fine.bin")).hexdigest())

    def test_a_rooms_core_under_a_lane_keeps_its_floor(self):
        free = slope()
        cut = ledge_notch.lower(BOX, free, [{"course": COURSE}], None)
        rows, columns = np.nonzero(cut)
        core = [int(columns.min()), int(columns.min()) + 4, int(rows.min()), int(rows.max()) + 1]      # [i0, i1, j0, j1]
        with tempfile.TemporaryDirectory() as folder:
            from bake.world_io import WorldFolder, read_fine_grid
            start = slope().astype(np.float16)
            world(folder, start, cores=[core])
            ledge_notch.cut(folder, planner_file(folder), lambda line: None)
            made = WorldFolder(folder)
            fine = read_fine_grid(made, made.load("world.json"))
            self.assertTrue(np.array_equal(fine[core[2]:core[3], core[0]:core[1]], start[core[2]:core[3], core[0]:core[1]]))
            self.assertFalse(np.array_equal(fine, start))

    def test_a_course_left_to_a_ladder_is_neither_cut_nor_shipped(self):
        with tempfile.TemporaryDirectory() as folder:
            from bake.world_io import WorldFolder, read_fine_grid
            start = slope().astype(np.float16)
            world(folder, start)
            report = ledge_notch.cut(folder, planner_file(folder, whole=False), lambda line: None)
            made = WorldFolder(folder)
            meta = made.load("world.json")
            self.assertEqual((report["ledges"], report["points"]), (0, 0))
            self.assertEqual((meta["ledges"]["count"], meta["ledges"]["planned"], meta["ledges"]["left_to_ladders"]), (0, 1, 1))
            self.assertTrue(np.array_equal(read_fine_grid(made, meta), start))

    def test_no_planner_file_changes_nothing(self):
        with tempfile.TemporaryDirectory() as folder:
            world(folder, slope().astype(np.float16))
            def held():
                out = {}
                for name in sorted(os.listdir(folder)):
                    with open(os.path.join(folder, name), "rb") as handle:
                        out[name] = handle.read()
                return out
            before = held()
            ledge_notch.cut(folder, None, lambda line: None)
            self.assertEqual(before, held())


if __name__ == "__main__":
    unittest.main()
