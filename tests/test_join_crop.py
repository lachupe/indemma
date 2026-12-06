"""A world folder cut to a block (tools/join_crop.py): two crops are byte-equal, every room wholly inside the block is kept with all its
rows, no row names a cut room, every grid index lies in the crop and reads what it read in the source, a key with no rule stops the crop."""
import gzip
import json
import os
import sys
import tempfile
import unittest
import zlib

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, ".."), os.path.join(HERE, "..", "tools")]

import join_crop  # noqa: E402
from bake import fineio  # noqa: E402
from bake.grid import FINE  # noqa: E402
from bake.world_io import WorldFolder, read_raster, read_runs, runs_labels  # noqa: E402

BOX = {"west": 10, "east": 15, "south": -3, "north": 0}
BLOCK = (11, 14, -2, -1)
ACROSS, DOWN = 6, 4
WIDE, POND_OUT, POND_IN, CAVE, FAR_CAVE, BED_IN, BED_OUT = "2000", "1000", "1008", "9001", "9002", "-5", "-6"


def rid(x, y):
    return str(1000 + (x - BOX["west"]) + ACROSS * (BOX["north"] - y))


def core_of(x0, x1, y):
    return [(x0 - BOX["west"]) * FINE + 2, (x1 - BOX["west"]) * FINE + 6, (BOX["north"] - y) * FINE + 2, (BOX["north"] - y) * FINE + 6]


def dump(folder, name, doc):
    with open(os.path.join(folder, name), "w", encoding="utf-8") as handle:
        json.dump(doc, handle)


def put(folder, name, data):
    with open(os.path.join(folder, name), "wb") as handle:
        handle.write(data)


def make_world(folder, seed=5):
    """A made-up world of 6 x 4 cells: a room a cell (one wide room over the two east cells of the river's row), a river of two reaches
    along y = -1 with a step between them, a pond outside the block and one inside, and every document the crop has a rule for."""
    rng = np.random.default_rng(seed)
    columns, rows = ACROSS * FINE, DOWN * FINE
    fine = (rng.random((rows, columns)) * 20).astype("<f2")
    cells = [(x, y) for y in range(BOX["north"], BOX["south"] - 1, -1) for x in range(BOX["west"], BOX["east"] + 1)]
    single = [(x, y) for x, y in cells if not (y == -1 and x >= 14)]
    rooms = {rid(x, y): {"floor": float(n), "sides": "FFFF", "core": core_of(x, x, y)} for n, (x, y) in enumerate(single)}
    rooms[WIDE] = {"floor": 3.0, "sides": "CCCC", "core": core_of(14, 15, -1)}
    rooms[BED_IN] = {"floor": 1.0, "bed": True, "core": core_of(12, 12, -2)}
    rooms[BED_OUT] = {"floor": 1.0, "bed": True, "core": core_of(13, 13, -2)}
    plates = {rid(x, y): {"f": 1.0, "c": [float(x), float(y)], "class": "field"} for x, y in single}
    plates[WIDE] = {"f": 3.0, "c": [14.5, -1.0], "class": "water", "water": True}
    plates["3000"] = {"f": 2.0, "c": [12.0, -2.0], "kind": "bridge"}
    plates["3001"] = {"f": 2.0, "c": [10.0, 0.0], "kind": "bridge"}
    runs = []
    for row in range(10, 14):
        runs.append([row, 0, 20, 1])
        runs.append([row, 20, 28, 3])
    for row in range(26, 30):
        runs.append([row, 2, 4, 2])
    for row in range(18, 22):
        runs.append([row, 18, 4, 4])
    runs = np.array(sorted(runs), "<i4")
    river = [rid(x, -1) for x in range(10, 14)]
    water = {
        "schema": 1, "tool": "made up", "what": "", "constants": {"step_q": 0.5}, "stats": {"carved": 1},
        "reaches": [{"id": 1, "level": 5.0, "kind": "river", "points": 80, "rooms": river[:2], "bbox": [0, 10, 19, 13]},
                    {"id": 2, "level": 4.0, "kind": "lake", "points": 16, "rooms": [POND_OUT + "9"], "bbox": [2, 26, 5, 29]},
                    {"id": 3, "level": 4.5, "kind": "river", "points": 112, "rooms": river[2:] + [WIDE], "bbox": [20, 10, 47, 13]},
                    {"id": 4, "level": 6.0, "kind": "lake", "points": 16, "rooms": [POND_IN], "bbox": [18, 18, 21, 21]}],
        "steps": [{"upper": 1, "lower": 3, "drop": 0.5, "lip": [[19, r] for r in range(10, 14)], "foot": [[20, r] for r in range(10, 14)]},
                  {"upper": 2, "lower": 1, "drop": 1.0, "lip": [[2, 26]], "foot": [[2, 13]]},
                  {"upper": 3, "lower": 1, "drop": 0.2, "lip": [[4, 12]], "foot": [[5, 12]]}],
        "rooms": dict({r: 1 for r in river[:2]}, **{river[2]: 3, river[3]: 3, WIDE: 3, POND_IN: 4, rid(10, -3): 2}),
        "bodies": {river[1]: river[0], river[2]: river[0], WIDE: river[0]},
        "vessels": [WIDE, river[1]], "deck_fronts": {WIDE: "dock", river[2]: "dock"}, "decks": {"3000": 7.0, "3001": 7.0},
        "docks": [{"room": "3000", "reach": 4, "floor": 7.0, "water_room": POND_IN}, {"room": "3001", "reach": 2, "floor": 7.0, "water_room": rid(10, -3)},
                  {"room": "3000", "reach": 3, "floor": 7.0, "water_room": WIDE}],
        "courses": [{"id": "RV.1", "reaches": 2, "start_room": river[0], "end_room": WIDE}],
        "checks": {"falls": 2, "shore_on_cell_lines_at": [[40, 3]]}, "marsh": {river[0]: {"share": 0.1}, river[1]: {"share": 0.2}},
        "marsh_steps": {}, "closed_sides": [[river[0], "north"], [river[1], "north"]], "open_corners": [[WIDE, "east", "north"], [river[2], "west", "north"]],
        "waded": [river[1], WIDE], "falls": [{"step": 0, "upper": 1, "lower": 3}]}
    heights = {
        "schema": 1, "made": "", "tool": "made up", "what": "", "rooms": rooms,
        "fixed": {"3000": {"floor": 7.0, "river": river[1]}, "3001": {"floor": 7.0, "river": river[0]}, "3002": {"floor": 7.0, "river": river[0]}},
        "hand_floors": [{"id": "HS.1", "rooms": [rid(12, -2)]}, {"id": "HS.2", "rooms": [rid(12, -2), rid(12, -3)]}],
        "statements": [{"id": "HS.3", "rooms": [rid(11, -2)], "neighbours": [rid(12, -2)]}, {"id": "HS.4", "rooms": [rid(11, -2)], "shore": [rid(10, -2)]}],
        "falls": [{"top": rid(13, -1), "foot": WIDE, "rooms": [rid(13, -1), WIDE]}, {"top": rid(12, -1), "foot": rid(13, -1), "rooms": [rid(12, -1), rid(13, -1)]}],
        "vacated": [[12, -2], [10, 0], [14, -1], [15, -1]], "overlaps": [[rid(11, -1), rid(11, -2)], [rid(11, -1), rid(10, -1)]],
        "marshiness": {river[0]: 0.3, river[1]: 0.2}, "marsh_land": [river[0], river[1]],
        "story": {"links": 2, "guarantees": [["hill", rid(11, -2), rid(12, -2), 1.0], ["hill", rid(11, -2), rid(11, -3), 1.0]], "hand_receipts": {"x": 1}},
        "report": {"rooms": len(rooms)}, "parity": {}, "unmet": [], "squeezed": [], "occupied": [], "storeys_dropped": [], "elevation_unpaired": []}
    surface = {
        "schema": 1, "mode": "release", "tool": "made up", "what": "", "cuts": {"side": 1}, "timing": {}, "corridors": {"count": 1}, "rivers": [{"id": "RV.1"}],
        "plates": plates,
        "steep_walks": [{"a": rid(11, -2), "b": rid(12, -2)}, {"a": rid(11, -2), "b": rid(10, -2)}],
        "features": {"gorges": [{"bridge": "3000"}, {"bridge": "3001"}], "open_water": [{"room": river[1], "side": "east"}, {"room": WIDE, "side": "west"}],
                     "entrances": {"known": True, "faces": [rid(12, -2) + " west", rid(10, 0) + " east"], "portal_cut_list": [rid(15, 0) + " east f 1.0"]}},
        "stand_does_not_fit": [rid(12, -2), WIDE], "edge_content": {rid(12, -2): ["west"], WIDE: ["east"]}, "deathtraps": [rid(13, -2), rid(15, -3)],
        "lips": [{"id": "a", "room": rid(12, -2)}, {"id": "b", "room": rid(10, -3)}],
        "sockets": {"what": "", "list": [{"id": "gem.in", "rooms": {rid(12, -2): "away"}, "bed": BED_IN},
                                         {"id": "gem.across", "rooms": {rid(13, -2): "away", rid(15, -2): "away"}, "bed": BED_OUT}],
                    "refused": [], "floor": [{"id": "gem.floor", "rooms": {rid(10, 0): "on"}}]},
        "house_pads": {"what": "", "list": [{"rooms": [rid(12, -2)]}, {"rooms": [rid(14, -2), rid(15, -2)]}]},
        "terraces": {"what": "", "list": [{"rooms": [rid(11, -2), rid(12, -2)]}, {"rooms": [rid(10, -1), rid(11, -1)]}]},
        "borders": {"rooms": {WIDE: "WFSF"}}}
    c12, c14 = rooms[rid(12, -2)]["core"], rooms[rid(14, -2)]["core"]
    probes = {"tool": "made up", "facts": [
        {"room": rid(12, -2), "side": "n", "probe": [c12[2] - 1, c12[0], c12[2] - 1, c12[0] + 1], "inner": [c12[2], c12[0]]},
        {"room": rid(14, -2), "side": "e", "probe": [c14[2], c14[1] + 3], "inner": [c14[2], c14[1] - 1]},
        {"room": rid(10, 0), "side": "s", "probe": [2, 2], "inner": [3, 3]}]}
    massifs = {"tool": "made up", "overlay": "", "massifs": [
        {"id": "MS.1", "rooms": [rid(11, -2), rid(12, -2)], "window_points": [16, 24, 8, 24], "cells": [[11, -2], [12, -2]]},
        {"id": "MS.2", "rooms": [rid(14, -2), rid(15, -2)], "window_points": [16, 24, 32, 48], "cells": [[14, -2], [15, -2]]}],
        "rooms": {rid(11, -2): {"massif": "MS.1"}, rid(12, -2): {"massif": "MS.1"}, rid(14, -2): {"massif": "MS.2"}, rid(15, -2): {"massif": "MS.2"}}}
    sites = {"schema": 1, "made": "", "tool": "made up", "what": "", "census": {"sites": 3}, "hand_problems": [], "undecided": {"space:x": {}},
             "sites": {"space:in": [{"site": 1, "entrances": [{"way": "a", "room": int(rid(12, -2))}]}],
                       "space:out": [{"site": 1, "entrances": [{"way": "b", "room": int(rid(10, 0))}]}],
                       "space:far": [{"site": 1, "entrances": [{"way": "c", "room": int(FAR_CAVE)}]}]}}
    edges = {"schema": 1, "counts": {"open": 4}, "rooms": 30, "world": {WIDE: [1, 2]}, "doors": {WIDE + ":east": {}},
             "models": {rid(12, -2): "a.glb", WIDE: "b.glb", CAVE: "c.glb"},
             "frames": {"space:in": {"front": {"room": rid(12, -2)}, "rooms": {CAVE: [1.0]}}, "space:out": {"front": {"room": rid(10, 0)}, "rooms": {FAR_CAVE: [1.0]}},
                        "space:across": {"front": {"room": rid(13, -2)}, "rooms": {WIDE: [1.0]}}, "space:far": {"front": {"room": FAR_CAVE}, "rooms": {CAVE: [1.0]}}},
             "edges": [
        {"a": rid(11, -2), "b": rid(12, -2), "key": "in"}, {"a": rid(11, -2), "b": rid(10, -2), "key": "across"},
        {"a": rid(12, -2), "b": CAVE, "key": "mouth"}, {"a": CAVE, "b": FAR_CAVE, "key": "inside"}, {"a": rid(10, 0), "b": FAR_CAVE, "key": "out"}]}
    classes = rng.integers(0, 255, (DOWN * 2, ACROSS * 2, 4), dtype=np.uint8)
    mask = rng.integers(0, 2, (DOWN, ACROSS), dtype=np.uint8)
    cuts = rng.integers(0, 4, (rows, columns), dtype=np.uint8)
    rock = rng.integers(0, 255, (DOWN * 2, ACROSS * 2, 2), dtype=np.uint8)
    sea = rng.integers(0, 2, (DOWN * 2, ACROSS * 2), dtype=np.uint8)
    coarse = rng.random((DOWN * 2, ACROSS * 2)).astype("<f2")
    data = fineio.encode_fine(fine)
    world = {
        "schema": 1, "box": dict(BOX),
        "height": {"file": "height.bin", "width": ACROSS * 2, "height": DOWN * 2, "texels_per_room": 2},
        "height_fine": {"file": "height_fine.bin", "width": columns, "height": rows, "points_per_cell": FINE, "codec": "zstd"},
        "classes": {"file": "classes.bin", "width": ACROSS * 2, "height": DOWN * 2},
        "doors": {"list": [{"room": rid(12, -2), "side": "west"}, {"room": WIDE, "side": "east"}], "held": {}},
        "anchors": [{"room": rid(12, -2), "name": "in"}, {"room": rid(10, 0), "name": "out"}],
        "fit": {"named": []}, "heights": {"rooms": len(rooms)},
        "surface": {"areas": [[10, -3, 15, 0]], "document": "surface.json",
                    "mask": {"file": "surface_mask.bin", "width": ACROSS, "height": DOWN, "format": "1 bit a cell, least significant bit first"},
                    "cuts": {"file": "cuts.bin", "width": columns, "height": rows, "format": "R8"},
                    "rock": {"file": "rock.bin", "width": ACROSS * 2, "height": DOWN * 2, "format": "RG8"},
                    "cover": {"file": "cover.bin", "width": ACROSS * 3, "height": DOWN},
                    "water": {"file": "water.json", "runs": "water.bin", "reaches": 4, "runs_count": int(len(runs)), "steps": 3}}}
    put(folder, "height_fine.bin", data)
    put(folder, "height.bin", zlib.compress(coarse.tobytes()))
    put(folder, "classes.bin", zlib.compress(classes.tobytes()))
    put(folder, "surface_mask.bin", zlib.compress(np.packbits(mask.ravel(), bitorder="little").tobytes()))
    put(folder, "cuts.bin", zlib.compress(cuts.tobytes()))
    put(folder, "rock.bin", zlib.compress(rock.tobytes()))
    put(folder, "sea_mask.bin", zlib.compress(sea.tobytes()))
    put(folder, "water.bin", zlib.compress(runs.tobytes()))
    put(folder, "water_sheet.bin", b"written by the join")
    put(folder, "edges.json.gz", gzip.compress(json.dumps(edges).encode()))
    dump(folder, "sea_mask.json", {"file": "sea_mask.bin", "tool": "made up", "width": ACROSS * 2, "height": DOWN * 2, "sea_texels": int(sea.sum())})
    people = {"schema": 3, "tool": "made up", "what": "", "census": {"area": 2}, "unseated": 0, "ids": {rid(12, -2): "elven", WIDE: "dwarven", CAVE: "orcish"},
              "people": {"mm:" + WIDE: "dwarven"}, "by": {"mm:" + WIDE: "area"}}
    for name, doc in (("world.json", world), ("heights.json", heights), ("surface.json", surface), ("water.json", water),
                      ("side_probes.json", probes), ("massifs.json", massifs), ("sites.json", sites), ("people.json", people)):
        dump(folder, name, doc)
    return {"mask": mask, "sea": sea, "classes": classes, "cuts": cuts, "rock": rock, "coarse": coarse}


def inside(room):
    """Whether a made-up room's whole core lies in BLOCK."""
    n = int(room) - 1000
    if not 0 <= n < ACROSS * DOWN:
        return room in (BED_IN, "3000")
    x, y = BOX["west"] + n % ACROSS, BOX["north"] - n // ACROSS
    return BLOCK[0] <= x <= BLOCK[1] and BLOCK[2] <= y <= BLOCK[3]


def strings(value, skip=()):
    """Every string a document holds, keys too, but under the top-level keys `skip`."""
    todo = [v for k, v in value.items() if k not in skip] if isinstance(value, dict) else [value]
    while todo:
        x = todo.pop()
        if isinstance(x, dict):
            for k, v in x.items():
                yield k
                todo.append(v)
        elif isinstance(x, list):
            todo.extend(x)
        elif isinstance(x, str):
            yield x


class JoinCropTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.source = os.path.join(self.tmp.name, "source")
        os.mkdir(self.source)
        self.made = make_world(self.source)
        self.out = os.path.join(self.tmp.name, "crop")
        self.note = join_crop.crop(self.source, self.out, BLOCK)
        self.src, self.got = WorldFolder(self.source), WorldFolder(self.out)
        self.known = set(self.src.load("heights.json")["rooms"]) | set(self.src.load("surface.json")["plates"]) | set(self.src.load("water.json")["rooms"])
        self.kept = set(self.note["rooms"])
        self.di, self.dj = self.note["offset_points"]

    def tearDown(self):
        self.tmp.cleanup()

    def documents(self):
        for name in sorted(join_crop.DOCUMENTS) + ["world.json"]:
            yield name, self.got.load(name)
        for name in sorted(join_crop.GZIPPED):
            yield name, json.loads(gzip.decompress(self.got.read_bytes(name)))

    def test_two_crops_are_byte_equal(self):
        again = os.path.join(self.tmp.name, "again")
        join_crop.crop(self.source, again, BLOCK)
        self.assertEqual(sorted(os.listdir(self.out)), sorted(os.listdir(again)))
        for name in os.listdir(self.out):
            with open(os.path.join(self.out, name), "rb") as a, open(os.path.join(again, name), "rb") as b:
                self.assertEqual(a.read(), b.read(), name)

    def test_the_rooms_wholly_inside_are_kept_with_their_rows(self):
        expected = {r for r in self.known if inside(r)}
        self.assertEqual(self.kept, expected)
        self.assertTrue(expected)
        heights, plates, water = self.got.load("heights.json")["rooms"], self.got.load("surface.json")["plates"], self.got.load("water.json")
        was_h, was_p, was_w = self.src.load("heights.json")["rooms"], self.src.load("surface.json")["plates"], self.src.load("water.json")
        fine, source_fine = self.got.fine, self.src.fine
        labels, source_labels = runs_labels(read_runs(self.got), fine.shape), runs_labels(read_runs(self.src), source_fine.shape)
        old = self.note["reaches_from"]
        for room in expected:
            self.assertEqual(room in heights, room in was_h, room)
            self.assertEqual(room in plates, room in was_p, room)
            self.assertEqual(room in water["rooms"], room in was_w["rooms"], room)
            if room in plates:
                self.assertEqual(plates[room], was_p[room])
            if room in water["rooms"]:
                reach = water["reaches"][water["rooms"][room] - 1]
                self.assertEqual(old[reach["id"] - 1], was_w["rooms"][room])
                self.assertIn(room, reach["rooms"])
            if room in heights:
                i0, i1, j0, j1 = heights[room]["core"]
                a0, a1, b0, b1 = was_h[room]["core"]
                self.assertEqual(fine[j0:j1, i0:i1].tobytes(), source_fine[b0:b1, a0:a1].tobytes())
                self.assertEqual((old + [0])[labels[j0, i0] - 1] if labels[j0, i0] else 0, int(source_labels[b0, a0]))

    def test_no_row_names_a_cut_room(self):
        cut = self.known - self.kept
        self.assertIn(WIDE, cut)
        self.assertIn(BED_OUT, cut)
        for name, doc in self.documents():
            named = set(strings(doc, join_crop.IDENTIFIERS.get(name, ()))) & cut
            self.assertEqual(named, set(), name)
            words = {s.split(" ")[0] for s in strings(doc)} | {s.split(":")[0] for s in strings(doc)}
            self.assertEqual(words & cut - set(strings(doc)), set(), name)
        entrances = [e["room"] for rows in self.got.load("sites.json")["sites"].values() for site in rows for e in site["entrances"]]
        self.assertEqual([str(r) for r in entrances], [rid(12, -2)])
        edges = json.loads(gzip.decompress(self.got.read_bytes("edges.json.gz")))
        self.assertEqual([e["key"] for e in edges["edges"]], ["in", "mouth"])
        self.assertEqual(sorted(edges["frames"]), ["space:in"])
        self.assertEqual(sorted(edges["models"]), sorted([rid(12, -2), CAVE]))
        self.assertEqual(sorted(self.got.load("people.json")["ids"]), sorted([rid(12, -2), CAVE]))

    def test_the_reaches_are_numbered_again_in_their_order(self):
        water, runs = self.got.load("water.json"), read_runs(self.got)
        ids = [r["id"] for r in water["reaches"]]
        self.assertEqual(ids, list(range(1, len(ids) + 1)))
        old = self.note["reaches_from"]
        self.assertEqual(old, sorted(old))
        self.assertEqual(len(old), len(ids))
        self.assertLess(len(ids), len(self.src.load("water.json")["reaches"]))
        self.assertLessEqual(int(runs[:, 3].max()), len(ids))
        self.assertGreaterEqual(int(runs[:, 3].min()), 1)
        counted = np.bincount(runs[:, 3], weights=runs[:, 2], minlength=len(ids) + 1)
        for reach in water["reaches"]:
            self.assertEqual(reach["points"], int(counted[reach["id"]]))
        for room, reach in water["rooms"].items():
            self.assertIn(reach, ids)
        meta = self.got.load("world.json")["surface"]["water"]
        self.assertEqual((meta["reaches"], meta["runs_count"], meta["steps"]), (len(ids), len(runs), len(water["steps"])))

    def test_every_grid_index_lies_in_the_crop_and_reads_the_same(self):
        fine = self.got.fine
        rows, columns = fine.shape
        self.assertEqual((rows, columns), ((BLOCK[3] - BLOCK[2] + 1) * FINE, (BLOCK[1] - BLOCK[0] + 1) * FINE))
        self.assertEqual(fine.tobytes(), np.ascontiguousarray(self.src.fine[self.dj:self.dj + rows, self.di:self.di + columns]).tobytes())
        labels = runs_labels(read_runs(self.got), fine.shape)
        source_labels = runs_labels(read_runs(self.src), self.src.fine.shape)[self.dj:self.dj + rows, self.di:self.di + columns]
        old = np.array([0] + self.note["reaches_from"])
        self.assertEqual(old[labels].tobytes(), source_labels.astype(old.dtype).tobytes())
        water = self.got.load("water.json")
        self.assertTrue(water["steps"])
        for step in water["steps"]:
            for end, points in ((step["upper"], step["lip"]), (step["lower"], step["foot"])):
                for x, y in points:
                    self.assertEqual(int(labels[y, x]), end)
        for reach in water["reaches"]:
            if reach.get("bbox"):
                i0, j0, i1, j1 = reach["bbox"]
                self.assertTrue(0 <= i0 <= i1 < columns and 0 <= j0 <= j1 < rows)
                ys, xs = np.nonzero(labels == reach["id"])
                self.assertTrue(i0 <= xs.min() and xs.max() <= i1 and j0 <= ys.min() and ys.max() <= j1)
        facts = self.got.load("side_probes.json")["facts"]
        self.assertEqual([f["room"] for f in facts], [rid(12, -2)])
        for fact in facts:
            for field in ("probe", "inner"):
                for j, i in zip(fact[field][0::2], fact[field][1::2]):
                    self.assertTrue(0 <= j < rows and 0 <= i < columns)
        massifs = self.got.load("massifs.json")
        self.assertEqual([m["id"] for m in massifs["massifs"]], ["MS.1"])
        self.assertEqual(set(massifs["rooms"]), {rid(11, -2), rid(12, -2)})
        j0, j1, i0, i1 = massifs["massifs"][0]["window_points"]
        self.assertTrue(0 <= j0 <= j1 <= rows and 0 <= i0 <= i1 <= columns)
        for cell in self.got.load("heights.json")["vacated"]:
            self.assertTrue(BLOCK[0] <= cell[0] <= BLOCK[1] and BLOCK[2] <= cell[1] <= BLOCK[3])

    def test_every_raster_is_cut_by_its_texels_a_cell(self):
        meta = self.got.load("world.json")
        self.assertEqual(meta["box"], {"west": BLOCK[0], "east": BLOCK[1], "south": BLOCK[2], "north": BLOCK[3]})
        ci, cj, across, down = BLOCK[0] - BOX["west"], BOX["north"] - BLOCK[3], BLOCK[1] - BLOCK[0] + 1, BLOCK[3] - BLOCK[2] + 1

        def part(grid, per):
            return np.ascontiguousarray(grid[cj * per:(cj + down) * per, ci * per:(ci + across) * per])
        self.assertEqual(read_raster(self.got, meta["classes"], np.uint8, 4).tobytes(), part(self.made["classes"], 2).tobytes())
        self.assertEqual(read_raster(self.got, meta["surface"]["cuts"]).tobytes(), part(self.made["cuts"], FINE).tobytes())
        self.assertEqual(read_raster(self.got, meta["surface"]["rock"], np.uint8, 2).tobytes(), part(self.made["rock"], 2).tobytes())
        self.assertEqual(read_raster(self.got, meta["height"], "<f2").tobytes(), part(self.made["coarse"], 2).tobytes())
        sea = self.got.load("sea_mask.json")
        self.assertEqual(read_raster(self.got, sea).tobytes(), part(self.made["sea"], 2).tobytes())
        self.assertEqual(sea["sea_texels"], int(part(self.made["sea"], 2).sum()))
        from bake import straight_faces
        self.assertEqual(straight_faces.owned_mask(self.got, meta).tolist(), part(self.made["mask"], 1).astype(bool).tolist())
        spec = meta["height_fine"]
        data = self.got.read_bytes(spec["file"])
        import hashlib
        self.assertEqual((spec["sha256"], spec["bytes"]), (hashlib.sha256(data).hexdigest(), len(data)))
        self.assertEqual(meta["surface"]["areas"], [[BLOCK[0], BLOCK[2], BLOCK[1], BLOCK[3]]])

    def test_a_file_the_source_lacks_is_named(self):
        self.assertEqual(self.note["missing"], [])
        os.remove(os.path.join(self.source, "rock.bin"))
        os.remove(os.path.join(self.source, "people.json"))
        note = join_crop.crop(self.source, os.path.join(self.tmp.name, "lacking"), BLOCK)
        self.assertEqual(note["missing"], ["people.json", "rock.bin"])

    def test_what_the_join_writes_is_not_carried(self):
        for name in join_crop.WRITTEN_BY_THE_JOIN:
            self.assertFalse(os.path.exists(os.path.join(self.out, name)), name)
        self.assertNotIn("falls", self.got.load("water.json"))

    def test_a_key_with_no_rule_stops_the_crop(self):
        for name in ("heights.json", "surface.json", "water.json"):
            doc = self.src.load(name)
            doc["a_new_field"] = [WIDE]
            dump(self.source, name, doc)
            with self.assertRaises(join_crop.NoRule) as raised:
                join_crop.crop(self.source, os.path.join(self.tmp.name, "refused_" + name), BLOCK)
            self.assertIn("a_new_field", str(raised.exception))
            self.assertIn(name, str(raised.exception))
            del doc["a_new_field"]
            dump(self.source, name, doc)

    def test_a_file_the_join_reads_with_no_rule_stops_the_crop(self):
        for name in join_crop.NO_RULE_YET:
            put(self.source, name, b"x")
            with self.assertRaises(join_crop.NoRule) as raised:
                join_crop.crop(self.source, os.path.join(self.tmp.name, "refused_" + name), BLOCK)
            self.assertIn(name, str(raised.exception))
            os.remove(os.path.join(self.source, name))

    def test_a_block_outside_the_box_is_refused(self):
        with self.assertRaises(ValueError):
            join_crop.crop(self.source, os.path.join(self.tmp.name, "outside"), (9, 14, -2, -1))


if __name__ == "__main__":
    unittest.main()
