"""BAKE.240: step 7s asks a fact of a kit, a model or a table once, not once a side piece, and each later record still names the file it came from.

    python3 -m unittest tests.test_side_idle
"""
import builtins
import json
import os
import random
import struct
import tempfile
import unittest
from types import SimpleNamespace
from unittest import mock

import numpy as np

from bake.room_rules import wall_kits
from bake.shared import code_ran, glb, world_io
from bake.side_pieces import side_canopy, side_fallen, side_frames, side_kits, side_one_wall, side_variants

KITS = os.path.realpath(os.path.join(wall_kits.PROJECT, "data", "props", "wall_kits.json"))


def model(path, value):
    body = json.dumps({"a": value}).encode()
    body += b" " * (-len(body) % 4)
    with open(path, "wb") as handle:
        handle.write(struct.pack("<4sII", b"glTF", 2, 20 + len(body)) + struct.pack("<II", len(body), glb.JSON_CHUNK) + body)


def taken(doc):
    return doc["a"]


def recorded(call):
    with code_ran.span("a later piece") as run:
        call()
    return {os.path.realpath(path) for path in run.handed_data()}, run.code()


class AModelIsOpenedOnce(unittest.TestCase):
    def setUp(self):
        self.folder = self.enterContext(tempfile.TemporaryDirectory())
        self.path = os.path.realpath(os.path.join(self.folder, "wall.glb"))
        model(self.path, 7)

    def measure(self):
        return glb.measure(self.path, taken)

    def test_many_askers_do_not_open_the_file_again(self):
        self.measure()
        self.measure()
        opened = []
        real = builtins.open

        def counted(path, *args, **kwargs):
            opened.append(path)
            return real(path, *args, **kwargs)
        with mock.patch.object(builtins, "open", counted):
            self.assertEqual([self.measure() for _ in range(50)], [7] * 50)
        self.assertEqual(opened, [])

    def test_every_later_record_names_the_model(self):
        self.measure()
        for _ in range(3):
            data, code = recorded(self.measure)
            self.assertIn(self.path, data)
            self.assertIn("bake/shared/glb.py", code)

    def test_a_size_that_came_from_the_store_still_records_the_model(self):
        os.mkdir(os.path.join(self.folder, "assets"))
        path = os.path.realpath(os.path.join(self.folder, "assets", "wall.glb"))
        model(path, 7)
        with mock.patch.multiple(side_kits, HERE=self.folder, _BOXES={"wall": 7}, _first_mesh_box=taken):
            for _ in range(3):
                self.assertIn(path, recorded(lambda: side_kits.box("wall"))[0])


class KitsAreSortedIntoLinesOnce(unittest.TestCase):
    def test_the_tables_are_made_once(self):
        for made in (side_one_wall.lines, side_one_wall.by_file, side_one_wall.families):
            self.assertIs(made(), made(), made.__name__)

    def test_every_later_record_names_the_kit_table(self):
        for made in (side_one_wall.lines, side_one_wall.by_file, side_one_wall.families):
            made()
            for _ in range(2):
                data, code = recorded(made)
                self.assertIn(KITS, data, made.__name__)
                self.assertIn("bake/side_pieces/side_one_wall.py", code)
                self.assertIn("bake/room_rules/wall_kits.py", code)


class ARuinAsksEachKitOnce(unittest.TestCase):
    def test_a_kit_on_many_edges_is_asked_once(self):
        kits = sorted(wall_kits.kits())[:6]
        edges = [{"key": "%d:east|" % i, "kit_a": {"kit": kits[i % 6]}, "kit_b": {"face_kit": kits[(i + 1) % 6], "kit": "never"} if i % 2 else None}
                 for i in range(60)]
        alone = {}
        for e in edges:
            alone.update(side_fallen.ruin_makes([e]))
        with mock.patch.object(wall_kits, "people_of", side_effect=wall_kits.people_of) as asked:
            self.assertEqual(side_fallen.ruin_makes(edges), alone)
        self.assertLessEqual(asked.call_count, len(kits) + 1)


class PiecesOfOneModelShareTheirAnswer(unittest.TestCase):
    def test_a_column_of_thickness_is_each_pieces_own(self):
        boxes = {"a": ([-1.0, 0.0, -0.3], [1.0, 2.0, 0.2]), "b": ([-1.0, 0.0, -0.1], [1.0, 2.0, 0.7])}
        rng = random.Random(3)
        meshes = ("kit:a", "kit:a:m", "kit:b", side_kits.lining_name("a"), side_kits.lining_name("b"), "rock")
        ps = [SimpleNamespace(role=rng.choice((side_kits.KIT, side_kits.LINING, "core")), mesh=rng.choice(meshes), deep=rng.choice((0.5, 1.0)),
                              wr=rng.choice((0.4, 1.1))) for _ in range(300)]
        with mock.patch.object(side_kits, "box", side_effect=boxes.__getitem__) as asked:
            alone = [side_kits.thin_of(p) for p in ps]
            asked.reset_mock()
            self.assertEqual(side_kits.thins(ps), alone)
        self.assertLessEqual(asked.call_count, 2 * len({(p.role, p.mesh, p.deep, p.wr) for p in ps}))

    def test_a_column_of_models_is_each_pieces_own_choice(self):
        rng = random.Random(5)
        rows = side_variants.families()
        meshes = sorted(rows) + ["no family"]
        ps = [SimpleNamespace(mesh=rng.choice(meshes), kind=rng.choice(("fence", "hedge", "bramble")), x=rng.uniform(0, 99), y=rng.uniform(0, 99))
              for _ in range(400)]
        keys = ["%d:%s|" % (rng.randrange(20), rng.choice(("east", "north"))) for _ in ps]
        closes = [rng.random() < 0.5 for _ in ps]
        long = next(m for row in rows.values() for m in row.get("pairs", {}))
        places = {"desolation": {"3": ("burnt",)}, "people": {"4": "hobbit"}, "hand": {("5", "east"): long}, "housed": {}}
        alone = [side_variants.choose(p.mesh, p.kind, k, p.x, p.y, c, places)[0] for p, k, c in zip(ps, keys, closes, strict=True)]
        with mock.patch.object(side_variants, "families", side_effect=side_variants.families) as asked:
            self.assertEqual(side_variants.column(ps, keys, closes, places).tolist(), alone)
        self.assertEqual(asked.call_count, 1)


class ATreeFarFromEveryDeck(unittest.TestCase):
    def test_the_ground_is_read_only_where_a_crown_reaches_a_deck(self):
        sp = SimpleNamespace(sm=SimpleNamespace(TREE_REACH=0.5))
        rng = random.Random(7)
        decks = [(x, y, x + 16.0, y + 16.0, rng.uniform(1.0, 12.0)) for x, y in ((0.0, 0.0), (16.0, 0.0), (200.0, 200.0))]
        ground = SimpleNamespace(at=mock.Mock(side_effect=lambda x, y: 0.05 * x + 0.02 * y))
        for _ in range(200):
            p = SimpleNamespace(x=rng.uniform(-20, 240), y=rng.uniform(-20, 240), h=rng.uniform(2, 12), lift=rng.choice((0.0, 0.5)), wr=rng.uniform(0.2, 4))
            foot = side_canopy.top_of(ground, p.x, p.y, p.wr)
            reach = sp.sm.TREE_REACH * p.h
            under = [floor for x0, y0, x1, y1, floor in decks
                     if max(x0 - p.x, p.x - x1, 0.0) ** 2 + max(y0 - p.y, p.y - y1, 0.0) ** 2 < reach ** 2]
            most = min((floor - side_canopy.DECK_UNDER - foot - p.lift for floor in under if foot < floor), default=float("inf"))
            ground.at.reset_mock()
            self.assertEqual(side_canopy.headroom(sp, decks, ground, p), most)
            self.assertEqual(bool(ground.at.call_count), bool(under))


class TheSurfaceIsParsedOnce(unittest.TestCase):
    def test_one_document_for_every_reader_of_a_folder(self):
        folder = world_io.WorldFolder("nowhere", given={"surface.json": b'{"lips": [1]}'})
        self.assertEqual(world_io.surface_of(folder), {"lips": [1]})
        self.assertIs(world_io.surface_of(folder), world_io.surface_of(folder))
        fresh = folder.load("surface.json")
        fresh["lips"].append(2)
        self.assertEqual(world_io.surface_of(folder), {"lips": [1]})


def by_the_rule(grid, steps):
    rows, cols = grid.shape
    for _ in range(steps):
        before = grid.copy()
        for r in range(rows):
            for c in range(cols):
                if np.isnan(before[r, c]):
                    near = [before[a, b] for a, b in ((r - 1, c), (r + 1, c), (r, c - 1), (r, c + 1)) if 0 <= a < rows and 0 <= b < cols]
                    near = [v for v in near if not np.isnan(v)]
                    grid[r, c] = min(near) if near else np.nan
    return grid


class FloorsSpreadPastTheirRooms(unittest.TestCase):
    def test_each_step_takes_the_lowest_neighbour_of_the_step_before(self):
        rng = np.random.default_rng(11)
        for _ in range(60):
            rows, cols = rng.integers(1, 16, 2)
            grid = np.full((rows, cols), np.nan)
            for _ in range(rng.integers(0, 4)):
                r, c = rng.integers(0, rows), rng.integers(0, cols)
                grid[r:r + rng.integers(1, 5), c:c + rng.integers(1, 5)] = rng.choice([0.5, 1.5, -2.0, 3.0])
            kept, steps = grid.copy(), int(rng.integers(0, 9))
            np.testing.assert_array_equal(side_frames.spread_floors(grid, steps), by_the_rule(grid.copy(), steps))
            np.testing.assert_array_equal(grid, kept)


if __name__ == "__main__":
    unittest.main()
