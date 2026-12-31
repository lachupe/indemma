import hashlib
import json
import os
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import numpy as np

from bake.edges import door_sites
from bake.inputs import hand_layers, hand_readers, room_reading
from bake.planes import abrupt_face, laid_ground, mouth_land, small_seats
from bake.shared import paths
from bake.shared.common import WATER_TERRAINS
from bake.shared.grid import FINE
from bake.shared.land_samples import load_fine
from bake.shared.world_io import WorldFolder, read_runs, runs_labels
from bake.sockets import socket_bed
from bake.water import water_verdict
from tests import test_planes_tiles

ROOT = Path(__file__).resolve().parents[1]
WORLD = ROOT / "data" / "world"
HOUSE = (386, -76)
VALLEY, CASTLE_HILL = "GP.1", "GP.2"
LAND_HAND = "data/overlays/land_hand.json"
SIDES = {"n": "north", "e": "east", "s": "south", "w": "west"}
HEIGHT_ROUNDING = 0.011


def patches():
    return {p["id"]: p for p in hand_readers.read_ground_patches()}


def rooms_near(path, inside):
    """{room id: its row} of the map's rooms on the ground whose cell `inside(x, y)` takes."""
    return {str(i): r for i, r in room_reading.load(path).items() if r["at"][2] == 0 and inside(*r["at"][:2])}


def exits_of(row, kept):
    exits = [(SIDES[d], [str(t) for t in to if kept(str(t))], sorted(row["xf"].get(d, ()))) for d, to in row["exs"].items() if d in SIDES]
    return [e for e in exits if e[1]]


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
        levels = hand_levels()
        for patch in patches().values():
            for heights, water in zip(patch["heights"], patch["water"], strict=True):
                for height, mark in zip(heights, water, strict=True):
                    room = "" if mark == "." else patch["rooms"][int(mark) - 1]
                    if room in levels:
                        self.assertLessEqual(height, levels[room] - water_verdict.SHEET_BED + HEIGHT_ROUNDING, room)

    def middles(self):
        """{room of water: the names its middle's four points have in the patches' water}, of the rooms whose middle lies in a patch."""
        path = paths.map_path()
        if not os.path.exists(path):
            self.skipTest("no map at %s" % path)
        cells, out = laid_ground.by_cell(patches().values()), {}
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


class Doorways(unittest.TestCase):
    """The passes that write the land after a patch is laid and own what they write: a doorway's threshold lies at its room's floor
    (door_sites.hold()), a waymark stands on a level pad (small_seats.lay()). A patch drawn without them comes out of the bake with
    shelves in it, so it must already lie as they leave it."""

    def test_the_doorways_and_waymarks_on_a_patch_leave_it_as_it_is(self):
        if not (WORLD / "mouth_seats.json").exists():
            self.skipTest("no baked world")
        world = WorldFolder(str(WORLD))
        meta, rooms = world.load("world.json"), world.load("heights.json")["rooms"]
        box, shipped, plates = meta["box"], np.asarray(load_fine(world), np.float32), world.load("surface.json")["plates"]
        wet = runs_labels(read_runs(world), shipped.shape) > 0
        corridors = mouth_land.surface_of(world)["corridor_rows"]
        cores = [(i, tuple(r["core"])) for i, r in rooms.items() if len(r.get("core") or ()) == 4]
        for name, patch in patches().items():
            cells = laid_ground.by_cell([patch])
            laid = laid_ground.window(cells, box, (0, shipped.shape[0], 0, shipped.shape[1]))
            doors = [d for d in meta["doors"]["list"] if any(abs(d["x"] - x) <= 1 and abs(d["y"] - y) <= 1 for x, y in cells)]
            self.assertTrue(doors, name)
            whole = door_sites.whole_mask(shipped.shape, box, doors, rooms)
            land = np.where(laid.held, laid.height, shipped).astype(np.float32)
            met = land.copy()
            door_sites.hold(met, box, doors, rooms, wet=wet)
            met = np.where(whole, met, land)
            at = {d["room"] for d in doors}
            edges = [e for e in world.parsed("edges.json.gz")["edges"] if {str(e.get("a")), str(e.get("b"))} & at]
            small_seats.lay(edges, plates, met, box, wet, cores, corridors, whole)
            moved = np.argwhere(laid.held & (np.abs(met - land) > HEIGHT_ROUNDING))
            self.assertEqual([(int(j), int(i), float(met[j, i]), float(land[j, i])) for j, i in moved[:8]], [], (name, len(moved)))


class SolvedLand(unittest.TestCase):
    """The patch through the whole planes stage (tiles, laying, join, banks, pits, decks) on the rooms round Rivendell, moved into
    a small box of their own. The box cuts the river above the pools 7064 and 7065, whose level it therefore
    cannot decide."""
    maxDiff = None

    def rooms(self):
        path = paths.map_path()
        if not os.path.exists(path):
            self.skipTest("no map at %s" % path)
        near = rooms_near(path, lambda x, y: -5 <= x - HOUSE[0] <= 6 and -5 <= y - HOUSE[1] <= 6)
        levels = hand_levels()
        out = []
        for i, r in sorted(near.items(), key=lambda kv: int(kv[0])):
            out.append({"id": i, "x": r["at"][0] - HOUSE[0], "y": r["at"][1] - HOUSE[1], "terrain": r["terrain"], "name": r["name"],
                        "f": levels.get(i, 12.0 if r["terrain"] in WATER_TERRAINS else 20.0), "exits": exits_of(r, near.__contains__)})
        return out

    def test_the_join_leaves_every_held_point_its_height_and_water(self):
        patch = patches()[VALLEY]
        (x, y), box = patch["at"]["cell"], {"west": -10, "east": 11, "south": -10, "north": 11}
        moved = dict(patch, at={"cell": [x - HOUSE[0], y - HOUSE[1]], "point": patch["at"]["point"]})
        with tempfile.TemporaryDirectory() as root, mock.patch.object(hand_readers, "read_ground_patches", return_value=[moved]):
            folder = Path(root) / "valley"
            report, log = test_planes_tiles.TileReport().run_stage(folder, 1.0, 1, rooms=self.rooms(), size=8, cells=(-5, 6, -5, 6), box=box)
            self.assertEqual(json.loads(report)["failed"], [], log[-5:])
            got = differences(folder, moved, box, cut=("7064", "7065"))
        self.assertEqual({k: v[:8] for k, v in got.items()}, {"height": [], "water": [], "level": []}, {k: len(v) for k, v in got.items()})


HILL_BOX = {"west": 208, "east": 228, "south": -38, "north": -18}
HILL_CELLS = (212, 223, -33, -23)


class SolvedTownHill(unittest.TestCase):
    """The castle hill beside Fornost through the whole surface and planes stage, with the gem beds that stand on and beside it, the
    rooms round it at the floors they have, and today's land under them: a bed's rim and a hill's closed side are what could mark or
    cut a slope a person laid."""
    maxDiff = None

    def inputs(self):
        path = paths.map_path()
        if not os.path.exists(path) or not (WORLD / "height_fine.bin").exists():
            self.skipTest("no map or no baked land")
        world, box = WorldFolder(str(WORLD)), HILL_BOX
        whole, floors, plates = world.load("world.json")["box"], world.load("heights.json")["rooms"], world.load("surface.json")["plates"]
        west, east, south, north = HILL_CELLS
        near = {i: r for i, r in rooms_near(path, lambda x, y: west <= x <= east and south <= y <= north).items()
                if i in plates and [round(c) for c in plates[i]["c"]] == list(r["at"][:2])}
        keys, _ = room_reading.by_key(room_reading.load(path))
        gems = [g for g in hand_layers.gems() if isinstance(g["cells"][0], list)
                and any(west <= x <= east and south <= y <= north for x, y in g["cells"])]
        carriers = {r for g in gems for r in g.get("rooms") or ()}
        kept = {i for i in near if keys[int(i)] in carriers}
        rooms = [{"id": i, "x": r["at"][0], "y": r["at"][1], "terrain": r["terrain"], "name": r["name"], "desc": r["desc"] or "",
                  "f": floors[i]["floor"], "exits": exits_of(r, lambda to, i=i: to in near or i in kept)}
                 for i, r in sorted(near.items(), key=lambda kv: int(kv[0]))]
        rows = slice((whole["north"] - box["north"]) * FINE, (whole["north"] - box["south"] + 1) * FINE)
        columns = slice((box["west"] - whole["west"]) * FINE, (box["east"] - whole["west"] + 1) * FINE)
        land = np.asarray(load_fine(world))[rows, columns].astype(np.float32)
        sockets, refused = socket_bed.resolve(gems, {keys[int(i)]: i for i in near}, socket_bed.gem_pieces())
        self.assertFalse(refused)
        coarse = land.reshape(land.shape[0] // 4, 4, land.shape[1] // 4, 4).mean((1, 3)).astype(np.float32)
        summits = [s for s in hand_readers.read_hand_summits() if west <= s["at"][0] <= east and south <= s["at"][1] <= north]
        return rooms, {"sockets": sockets, "sockets_refused": [], "fine_old": land.astype(np.float16), "coarse": coarse, "summits": summits}

    def test_the_laid_hill_keeps_its_ledges_between_the_beds(self):
        patch, (rooms, extras) = patches()[CASTLE_HILL], self.inputs()
        stated = [{"id": "HS.T" + r["id"], "kind": "at", "rooms": [r["id"]], "height": r["f"], "reason": "r", "author": "a",
                   "made": "2026-12-31", "request": "t"} for r in rooms]
        with tempfile.TemporaryDirectory() as root:
            folder = Path(root) / "hill"
            report, log = test_planes_tiles.TileReport().run_stage(folder, 1.0, 1, rooms=rooms, size=12, cells=HILL_CELLS, box=HILL_BOX,
                                                                   extras=extras, stated=stated)
            self.assertEqual(json.loads(report)["failed"], [], log[-5:])
            got, world = differences(folder, patch, HILL_BOX), WorldFolder(str(folder))
            fine = np.asarray(load_fine(world), np.float64)
            cuts = world.raster("cuts").reshape(fine.shape)
            beds = {row["id"]: row for row in world.load("surface.json")["sockets"]["list"]}
        self.assertEqual({k: v[:8] for k, v in got.items()}, {"height": [], "water": [], "level": []}, {k: len(v) for k, v in got.items()})
        self.assertEqual({i: (b["laid"], b["drawn"]) for i, b in beds.items() if not (b["laid"] and b["drawn"])}, {})
        self.assertEqual(json.loads(report)["abrupt_face_sides"]["rims"], {})
        laid = laid_ground.window(laid_ground.by_cell([patch]), HILL_BOX, (0, fine.shape[0], 0, fine.shape[1]))
        self.assertEqual(np.argwhere(laid.held & (cuts & 3 > 0)).tolist(), [])
        beside = [r for r in rooms if any(abs(r["x"] - x) <= 1 and abs(r["y"] - y) <= 1 for x, y in laid_ground.by_cell([patch]))
                  and r["terrain"] not in WATER_TERRAINS]
        self.assertTrue(beside)
        for r in beside:
            row, column = (HILL_BOX["north"] - r["y"]) * FINE + FINE // 2, (r["x"] - HILL_BOX["west"]) * FINE + FINE // 2
            self.assertAlmostEqual(float(fine[row, column]), r["f"], delta=0.1, msg=r["id"])


class ShippedLand(unittest.TestCase):
    def test_the_baked_land_is_the_patch(self):
        if not (WORLD / "height_fine.bin").exists():
            self.skipTest("no baked land")
        world = WorldFolder(str(WORLD))
        rooms, levels, box = world.load("heights.json")["rooms"], hand_levels(), world.load("world.json")["box"]
        baked_from = world.load("manifest.json")["inputs"].get(LAND_HAND)
        older = baked_from != hashlib.sha256((ROOT / LAND_HAND).read_bytes()).hexdigest()
        for patch in patches().values():
            with self.subTest(patch["id"]):
                stated = [r for r in patch["rooms"] if r in levels]
                behind = [r for r in stated if abs(rooms[r]["floor"] - levels[r]) > 0.05]
                if behind or (older and not stated):
                    self.skipTest("the shipped land is older than %s: it waits for the next bake %s" % (patch["id"], ", ".join(behind)))
                got = differences(WORLD, patch, box)
                self.assertEqual({k: v[:8] for k, v in got.items()}, {"height": [], "water": [], "level": []}, {k: len(v) for k, v in got.items()})


class Parts(unittest.TestCase):
    def test_laid_points_are_walls_to_the_river_only_through_the_patch(self):
        part = np.array([abrupt_face.LAID, abrupt_face.WALL, abrupt_face.BED])
        guard = abrupt_face.Guard((3,), [0, 1, 2], [1.0, 2.0, 3.0], part)
        self.assertEqual(guard.laid().tolist(), [True, False, False])
        self.assertEqual(guard.walls().tolist(), [False, True, False])


if __name__ == "__main__":
    unittest.main()
