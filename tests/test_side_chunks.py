import json
import math
import os
import struct
import tempfile
import unittest
from unittest import mock

import numpy as np
from compression import zstd

from bake.shared import land_samples
from bake.shared.store import Store
from bake.side_chunks import banks, export, kinds, produce, rows, table
from bake.side_pieces import side_pieces_file, tile_pieces

MESHES = ["rock", "mound", "tree", "fence"]
ROLES = ["core", "frame", "kit_wall"]


def flat_land(height=0.0):
    box = {"west": -1, "east": 14, "south": -1, "north": 14}
    side = 16 * 8
    return tile_pieces.Land(box, np.full((side, side), height, np.float16), None)


def piece(tile, mesh, role, x, y, edge, w=150, h=60, variant=0):
    return {"tile": tile, "mesh": MESHES.index(mesh), "role": ROLES.index(role), "x": x, "y": y, "edge": edge, "w": w, "h": h,
            "variant": variant}


def encoded(edges, pieces):
    pieces = sorted(pieces, key=lambda p: (p["tile"], p["edge"]))
    rec = np.zeros(len(pieces), side_pieces_file.RECORD)
    tiles = []
    for k, one in enumerate(pieces):
        rec[k]["mesh"], rec[k]["role"], rec[k]["edge"] = one["mesh"], one["role"], one["edge"]
        rec[k]["x"], rec[k]["y"], rec[k]["w"], rec[k]["h"] = int(one["x"] / 64.0 * 65535), int(one["y"] / 64.0 * 65535), one["w"], one["h"]
        rec[k]["rgb"] = (107, 90, 69)
        rec[k]["variant"] = one["variant"]
        frame, storey, x, y = one["tile"]
        if not tiles or tiles[-1][4:] != [frame, storey] or tiles[-1][:2] != [x, y]:
            tiles.append([x, y, k, 0, frame, storey])
        tiles[-1][3] += 1
    head = {"schema": side_pieces_file.SCHEMA, "tile": 64.0, "meshes": MESHES, "roles": ROLES, "frames": ["", "space:test"], "edges": edges,
            "side_index": {"flags": [1] * len(edges)}, "tiles": tiles, "count": len(rec)}
    text = json.dumps(head).encode()
    return b"Z" + zstd.compress(b"SIDP" + struct.pack("<I", len(text)) + text + rec.tobytes())


def base_pieces():
    out = []
    for tx in range(3):
        for ty in range(3):
            out.append(piece((0, 0, tx, ty), "rock", "core", 30.0, 30.0, 0))
            out.append(piece((0, 0, tx, ty), "rock", "core", 34.0, 30.0, 0))
            out.append(piece((0, 0, tx, ty), "tree", "core", 20.0, 40.0, 1))
    out.append(piece((0, 0, 1, 1), "mound", "core", 62.0, 30.0, 2))
    out.append(piece((0, 0, 1, 1), "mound", "core", 63.0, 33.0, 2))
    out.append(piece((0, 0, 2, 1), "mound", "core", 1.0, 36.0, 2))
    out.append(piece((1, 0, 0, 0), "fence", "core", 10.0, 10.0, 3, variant=2))
    out.append(piece((1, 0, 0, 0), "rock", "frame", 12.0, 10.0, 3))
    return out


EDGES = ["10:north|", "11:east|", "12:west|", "13:south|"]


class SideChunks(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.world = self.tmp.name
        self.store = Store(os.path.join(self.world, "pieces.sqlite"))
        self.land = flat_land()
        self.said = []

    def tearDown(self):
        self.store.close()
        self.tmp.cleanup()

    def write(self, pieces, edges=EDGES):
        tile_pieces.put(self.store, encoded(edges, pieces), self.land)

    def run_once(self):
        return produce.run(self.store, say=self.said.append)

    def test_an_unchanged_replay_computes_and_writes_nothing(self):
        self.write(base_pieces())
        first = self.run_once()
        self.assertEqual(first["computed"], first["tiles"])
        before = self.store.reader().seq_now()
        self.write(base_pieces())
        self.assertEqual(self.run_once()["computed"], 0)
        self.assertEqual(self.store.reader().changed((tile_pieces.KIND, kinds.IN, kinds.ROWS), before), [])

    def test_a_moved_piece_wakes_only_its_own_tile(self):
        self.write(base_pieces())
        self.run_once()
        moved = base_pieces()
        moved[3 * 4]["x"] = 31.0
        self.write(moved)
        self.assertEqual(self.run_once()["computed"], 1)

    def test_a_bank_piece_wakes_the_neighbours_whose_banks_it_reaches(self):
        self.write(base_pieces())
        self.run_once()
        moved = base_pieces()
        moved[-5]["y"] = 31.0
        self.write(moved)
        self.assertEqual(self.run_once()["computed"], 2)

    def test_renumbered_edges_wake_nothing(self):
        self.write(base_pieces())
        self.run_once()
        shifted = [dict(one, edge=one["edge"] + 1) for one in base_pieces()]
        self.write(shifted, ["99:north|"] + EDGES)
        self.assertEqual(self.run_once()["computed"], 0)

    def test_the_land_wakes_only_the_world_storey_tiles(self):
        self.write(base_pieces())
        self.run_once()
        self.land = flat_land(1.0)
        self.write(base_pieces())
        self.assertEqual(self.run_once()["computed"], 9)

    def test_a_stopped_run_resumes_with_the_tiles_it_did_not_finish(self):
        self.write(base_pieces())
        made = rows.make
        calls = []

        def stop_after_two(*args):
            if len(calls) == 2:
                raise KeyboardInterrupt
            calls.append(1)
            return made(*args)

        with mock.patch.object(produce, "BATCH", 1), mock.patch.object(rows, "make", stop_after_two):
            with self.assertRaises(KeyboardInterrupt):
                self.run_once()
        again = self.run_once()
        self.assertEqual(again["computed"], again["tiles"] - 2)

    def test_a_removed_tile_is_removed(self):
        self.write(base_pieces())
        self.run_once()
        self.write([one for one in base_pieces() if one["tile"] != (1, 0, 0, 0)])
        result = self.run_once()
        self.assertEqual((result["computed"], result["gone"]), (0, 1))

    def test_the_file_reads_single_tiles_and_is_written_only_when_a_tile_changed(self):
        self.write(base_pieces())
        self.run_once()
        self.assertTrue(export.run(self.store, self.world, say=self.said.append))
        self.assertFalse(export.run(self.store, self.world, say=self.said.append))
        path = os.path.join(self.world, kinds.OUT)
        frames, index = export.read_index(path)
        self.assertEqual(len(index), 10)
        for key, blob in self.store.reader().all_bytes(kinds.ROWS).items():
            frame, storey, x, y = kinds.parse_key(key)
            self.assertEqual(export.read_chunk(path, frames, index, frame, storey, x, y), zstd.decompress(blob))
        self.assertIsNone(export.read_chunk(path, frames, index, "", 0, 9, 9))

    def test_rows_hold_every_closed_piece_but_the_banks_name_their_edges_and_carry_the_bakes_variant(self):
        self.write(base_pieces())
        self.run_once()
        tile = rows.decode(zstd.decompress(self.store.reader().get_bytes(kinds.ROWS, kinds.tile_key("", 0, 1, 1))))
        self.assertEqual(len(tile["rows"]), 3)
        self.assertEqual(sorted(tile["edges"]), ["10:north|", "11:east|", "12:west|"])
        trees = tile["rows"][tile["rows"]["flags"] & rows.TREE_ROW != 0]
        self.assertEqual(len(trees), 1)
        self.assertTrue(np.all(tile["rows"]["land"] == 0.0))
        self.assertEqual(len(tile["banks"]), 1)
        framed = rows.decode(zstd.decompress(self.store.reader().get_bytes(kinds.ROWS, kinds.tile_key("space:test", 0, 0, 0))))
        self.assertTrue(np.all(np.isnan(framed["rows"]["land"])))
        fence = framed["rows"][[framed["names"][m] == "fence" for m in framed["rows"]["mesh"]]]
        self.assertEqual(int(fence[0]["pick"]), 2)
        self.assertLess(float(framed["rows"][0]["nearest"]), 3.0)


class LandWindow(unittest.TestCase):
    def test_a_tile_piece_samples_its_land_as_the_whole_grid_does(self):
        rng = np.random.default_rng(7)
        box = {"west": -3, "east": 12, "south": -2, "north": 13}
        side = 16 * 8
        fine = rng.uniform(-4.0, 9.0, (side, side)).astype(np.float16)
        cuts = (rng.random((side, side)) < 0.2).astype(np.uint8) * rng.integers(1, 255, (side, side), dtype=np.uint8)
        land = tile_pieces.Land(box, fine, cuts)
        head, body = land.part(1, 2, 64.0)
        i0, i1, j0, j1 = head["window"]
        shape = (j1 - j0, i1 - i0)
        n = shape[0] * shape[1]
        window = table.Window(head, np.frombuffer(body, np.float16, n).reshape(shape), np.frombuffer(body, np.uint8, n, n * 2).reshape(shape))
        xs = rng.uniform(64.0 - 9.0, 128.0 + 9.0, 4000)
        zs = -rng.uniform(128.0 - 9.0, 192.0 + 9.0, 4000)
        whole = land_samples.sample_drawn_many(fine, cuts, box, xs / land_samples.CELL, -zs / land_samples.CELL)
        self.assertTrue(np.array_equal(window.at(xs, zs), whole))


class Banks(unittest.TestCase):
    def test_the_noise_stays_within_one(self):
        x = np.linspace(-500.0, 500.0, 2001)
        values = banks.noise(x, x * 0.37, banks.OUTLINE_WAVE, 11)
        self.assertLessEqual(float(np.max(np.abs(values))), 1.0)

    def test_a_chain_on_flat_land_is_one_low_bank_sunk_at_its_rim(self):
        centres = [(10.0 + 1.5 * k, -0.2, -20.0) for k in range(8)]
        made = banks.arrays_of(centres, [1.5] * 8, [0.6] * 8, [banks.colour8(107, 90, 69)] * 8, (0.0, -64.0, 64.0, 64.0), (0.0, 0.0),
                               lambda x, z: np.zeros(np.shape(x)))
        vertices, normals, colours, indices = made
        self.assertGreater(len(indices), 0)
        self.assertLessEqual(float(np.max(vertices[:, 1])), banks.CAP + 1e-6)
        self.assertGreater(float(np.max(vertices[:, 1])), 0.2)
        self.assertLess(float(np.min(vertices[:, 1])), 0.0)
        self.assertTrue(np.allclose(np.linalg.norm(normals, axis=1), 1.0, atol=1e-5))
        self.assertEqual(len(colours), len(vertices))

    def test_no_pieces_no_bank(self):
        self.assertIsNone(banks.arrays_of([], [], [], [], (0.0, -64.0, 64.0, 64.0), (0.0, 0.0), lambda x, z: np.zeros(np.shape(x))))


class Lines(unittest.TestCase):
    def test_a_straight_course_is_crossed_at_right_angles(self):
        across = rows.across_of([(float(k), 2.0) for k in range(6)])
        self.assertTrue(math.isclose(abs(across[2]), 1.0, abs_tol=1e-6))
        self.assertEqual(rows.across_of([(1.0, 1.0)]), (0.0, 0.0, 0.0))

    def test_the_nearest_opening(self):
        self.assertEqual(rows.nearest([], (0.0, 0.0)), math.inf)
        self.assertAlmostEqual(rows.nearest([(3.0, 4.0), (10.0, 0.0)], (0.0, 0.0)), 5.0, places=5)


if __name__ == "__main__":
    unittest.main()
