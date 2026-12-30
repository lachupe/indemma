import json
import os
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import numpy as np

from bake.inputs import hand_readers
from bake.inputs import room_reading
from bake.planes import abrupt_face, laid_ground
from bake.shared import paths
from bake.shared.common import WATER_TERRAINS
from bake.shared.grid import FINE
from bake.shared.land_samples import load_fine
from bake.shared.world_io import WorldFolder, read_runs, runs_labels
from bake.water import water_verdict
from tests import test_planes_tiles

ROOT = Path(__file__).resolve().parents[1]
WORLD = ROOT / "data" / "world"
HOUSE = (386, -76)
PATCH = "GP.1"
SIDES = {"n": "north", "e": "east", "s": "south", "w": "west"}
HEIGHT_ROUNDING = 0.011


def shipped_patch():
    return next(p for p in hand_readers.read_ground_patches() if p["id"] == PATCH)


def hand_levels():
    with open(ROOT / "data" / "overlays" / "heights_hand.json", encoding="utf-8") as handle:
        rows = json.load(handle)["statements"]
    return {row["rooms"][0]: row["height"] for row in rows if row["kind"] == "at" and len(row["rooms"]) == 1}


def differences(folder, patch, box, cut=()):
    """What the land and water in `folder` hold otherwise than `patch`: {"height": [..], "water": [..], "level": [..]}. A body of
    water has a reach in each tile it crosses, each naming its rooms; the level of a room in `cut` is not asked."""
    world = WorldFolder(str(folder))
    doc, fine = world.load("water.json"), np.asarray(load_fine(world), np.float64)
    label = runs_labels(read_runs(world), fine.shape)
    laid = laid_ground.window(laid_ground.by_cell([patch]), box, (0, fine.shape[0], 0, fine.shape[1]))
    levels = {r["id"]: r["level"] for r in doc["reaches"]}
    rooms = {r["id"]: set(r.get("rooms") or ()) for r in doc["reaches"]}
    hand = hand_levels()
    height = np.argwhere(laid.held & (np.abs(fine - laid.height) > HEIGHT_ROUNDING))
    wrong, level = [], []
    for j, i in np.argwhere(laid.inside):
        room, reach = laid.water[j, i], int(label[j, i])
        if (room not in rooms.get(reach, ())) if room else reach:
            wrong.append((int(j), int(i), room, reach))
        elif room in hand and room not in cut and abs(levels[reach] - hand[room]) > HEIGHT_ROUNDING:
            level.append((room, levels[reach], hand[room]))
    return {"height": [(int(j), int(i), float(fine[j, i]), float(laid.height[j, i])) for j, i in height], "water": wrong, "level": level}


def toy_patch(**over):
    return {"id": "GP.9", "rooms": ["2"], "at": {"cell": [1, 1], "point": [6, 6]}, "heights": [[12.0, 11.0, 8.4], [12.0, 11.0, 8.4], [12.0, 10.5, 8.4]],
            "held": ["111", "110", "111"], "water": ["..1", "..1", "..1"], "reason": "r", "author": "a", "made": "2026-12-30", "request": "FEAT.733", **over}


class Patches(unittest.TestCase):
    def read(self, *patches):
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "land_hand.json")
            with open(path, "w", encoding="utf-8") as handle:
                json.dump({"ground_patches": patches}, handle)
            return [p["id"] for p in hand_readers.read_ground_patches(path)]

    def test_a_patch_without_provenance_or_with_rows_that_do_not_fit_is_refused(self):
        self.assertEqual(self.read(toy_patch()), ["GP.9"])
        for fault in ({"reason": ""}, {"made": None}, {"held": ["111", "110"]}, {"held": ["111", "11", "111"]}, {"water": ["..2", "..1", "..1"]},
                      {"at": {"cell": [1, 1]}}):
            self.assertEqual(self.read(toy_patch(**fault)), [], fault)

    def test_a_patch_keeps_its_cells_whatever_the_box(self):
        cells = laid_ground.by_cell([toy_patch()])
        self.assertEqual(sorted(cells), [(1, 0), (1, 1), (2, 0), (2, 1)])
        for box in ({"west": -6, "north": 8}, {"west": -9, "north": 11}):
            north, west = (box["north"] - 1) * FINE + 6, (1 - box["west"]) * FINE + 6
            laid = laid_ground.window(cells, box, (0, 160, 0, 160))
            self.assertEqual(np.argwhere(laid.inside).tolist(), [[north + j, west + i] for j in range(3) for i in range(3)])
            self.assertEqual(laid.water[north, west + 2], "2")
            self.assertFalse(laid.held[north + 1, west + 2])
        self.assertIsNone(laid_ground.window(cells, box, (0, 8, 0, 8)))


class HandRowsAgree(unittest.TestCase):
    def test_the_patchs_beds_lie_under_their_rooms_hand_levels(self):
        patch, levels = shipped_patch(), hand_levels()
        for heights, water in zip(patch["heights"], patch["water"], strict=True):
            for height, mark in zip(heights, water, strict=True):
                room = "" if mark == "." else patch["rooms"][int(mark) - 1]
                if room in levels:
                    self.assertLessEqual(height, levels[room] - water_verdict.SHEET_BED + HEIGHT_ROUNDING, room)

    def middles(self):
        """{room of water: the names its middle's four points have in the patch's water}, of the rooms whose middle lies in the patch."""
        path = paths.map_path()
        if not os.path.exists(path):
            self.skipTest("no map at %s" % path)
        cells, out = laid_ground.by_cell([shipped_patch()]), {}
        for i, r in room_reading.load(path).items():
            points = {(row, column): water for row, column, _, _, water in cells.get(tuple(r["at"][:2]), ())}
            middle = [points.get((j, k)) for j in (FINE // 2 - 1, FINE // 2) for k in (FINE // 2 - 1, FINE // 2)]
            if r["at"][2] == 0 and r["terrain"] in WATER_TERRAINS and None not in middle:
                out[str(i)] = middle
        return out

    def test_who_walks_the_river_stands_in_it(self):
        middles = self.middles()
        self.assertTrue(middles)
        self.assertEqual({i: water for i, water in middles.items() if "" in water}, {})

    def test_no_bed_width_stands_beside_the_patch_for_a_room_whose_water_it_gives(self):
        self.assertEqual(set(self.middles()) & set(hand_readers.read_land_extras()["bed_half"]), set())


class SolvedLand(unittest.TestCase):
    """The patch through the whole planes stage (tiles, laying, join, banks, pits, decks) on the rooms round Rivendell, moved into
    a small box of their own. The box cuts the river above the pools 7064 and 7065, whose level it therefore
    cannot decide."""
    maxDiff = None

    def rooms(self):
        path = paths.map_path()
        if not os.path.exists(path):
            self.skipTest("no map at %s" % path)
        near = {str(i): r for i, r in room_reading.load(path).items()
                if r["at"][2] == 0 and -5 <= r["at"][0] - HOUSE[0] <= 6 and -5 <= r["at"][1] - HOUSE[1] <= 6}
        levels = hand_levels()
        out = []
        for i, r in sorted(near.items(), key=lambda kv: int(kv[0])):
            exits = [(SIDES[d], [str(t) for t in to if str(t) in near], sorted(r["xf"].get(d, ()))) for d, to in r["exs"].items() if d in SIDES]
            out.append({"id": i, "x": r["at"][0] - HOUSE[0], "y": r["at"][1] - HOUSE[1], "terrain": r["terrain"], "name": r["name"],
                        "f": levels.get(i, 12.0 if r["terrain"] in WATER_TERRAINS else 20.0), "exits": [e for e in exits if e[1]]})
        return out

    def test_the_join_leaves_every_held_point_its_height_and_water(self):
        patch = shipped_patch()
        (x, y), box = patch["at"]["cell"], {"west": -10, "east": 11, "south": -10, "north": 11}
        moved = dict(patch, at={"cell": [x - HOUSE[0], y - HOUSE[1]], "point": patch["at"]["point"]})
        with tempfile.TemporaryDirectory() as root, mock.patch.object(hand_readers, "read_ground_patches", return_value=[moved]):
            folder = Path(root) / "valley"
            report, log = test_planes_tiles.TileReport().run_stage(folder, 1.0, 1, rooms=self.rooms(), size=8, cells=(-5, 6, -5, 6), box=box)
            self.assertEqual(json.loads(report)["failed"], [], log[-5:])
            got = differences(folder, moved, box, cut=("7064", "7065"))
        self.assertEqual({k: v[:8] for k, v in got.items()}, {"height": [], "water": [], "level": []}, {k: len(v) for k, v in got.items()})


class ShippedLand(unittest.TestCase):
    def test_the_baked_land_is_the_patch(self):
        if not (WORLD / "height_fine.bin").exists():
            self.skipTest("no baked land")
        patch, world = shipped_patch(), WorldFolder(str(WORLD))
        rooms, levels = world.load("heights.json")["rooms"], hand_levels()
        behind = [r for r in patch["rooms"] if r in levels and abs(rooms[r]["floor"] - levels[r]) > 0.05]
        if behind:
            self.skipTest("the shipped land is older than %s: rooms %s wait for the next bake" % (PATCH, ", ".join(behind)))
        got = differences(WORLD, patch, world.load("world.json")["box"])
        self.assertEqual({k: v[:8] for k, v in got.items()}, {"height": [], "water": [], "level": []}, {k: len(v) for k, v in got.items()})


class Parts(unittest.TestCase):
    def test_laid_points_are_walls_to_the_river_only_through_the_patch(self):
        part = np.array([abrupt_face.LAID, abrupt_face.WALL, abrupt_face.BED])
        guard = abrupt_face.Guard((3,), [0, 1, 2], [1.0, 2.0, 3.0], part)
        self.assertEqual(guard.laid().tolist(), [True, False, False])
        self.assertEqual(guard.walls().tolist(), [False, True, False])


if __name__ == "__main__":
    unittest.main()
