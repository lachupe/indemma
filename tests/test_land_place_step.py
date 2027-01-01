# tier: fast
import json
import os
import sys
import tempfile
import unittest
import zlib
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from land_place_fixture import PAIR, TILES, Land, mini, other_ground, painted  # noqa: E402

from bake.far import far_rasters, land_drawn, land_found, land_place, land_place_check  # noqa: E402
from bake.far import land_place_file as lpf  # noqa: E402
from bake.paint import paint_tiles, secret_walks  # noqa: E402
from bake.shared.store import Store  # noqa: E402

WEST_TILE = (0, 0)
BOX = {"west": -4, "north": 4, "east": 35, "south": -35}


class Step(unittest.TestCase):
    MINI = (30, 40, 30, 20)

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        patched = mock.patch.object(lpf, "TONE_CODEC", 1)
        patched.start()
        self.addCleanup(patched.stop)
        self.points = painted()[:320, :320].copy()
        self.points[..., 1] = 255
        with open(os.path.join(self.tmp.name, "world.json"), "w", encoding="utf-8") as handle:
            raster = {"width": 320, "height": 320}
            json.dump({"box": BOX, "surface": {"paint": {"cells": [-4, -35, 35, 4], "points": {"file": "paint.bin", **raster}, "ways": {"file": "paint_ways.bin", **raster}}}}, handle)
        for name, part in (("paint.bin", self.points[..., :4]), ("paint_ways.bin", self.points[..., 4:])):
            with open(os.path.join(self.tmp.name, name), "wb") as handle:
                handle.write(zlib.compress(np.ascontiguousarray(part).tobytes()))

    def store(self, name, mini_tone=9.0, wide=9, home=0):
        store = Store(os.path.join(self.tmp.name, name))
        self.addCleanup(store.close)
        self.fill(store, mini_tone, wide, home)
        return store

    def fill(self, store, mini_tone, wide, home):
        changed = Land(change=other_ground(self.MINI, 14, mini_tone))
        roads = np.zeros((40, 40, 4), np.uint8)
        roads[6, 6] = (0, 0, home, 0)
        zero = np.zeros((40, 40, 4), np.uint8).tobytes()
        layers = {**dict.fromkeys(far_rasters.LAYERS, zero), "roads": roads.tobytes(), "offsets": bytes([128]) * len(zero)}
        meta = {"west": -4, "north": 4, "width": 40, "height": 40, "mask_texels": 1}
        layers[far_rasters.MASK] = bytes(far_rasters.mask_bytes(40, 40, 1))
        far_rasters.put(store, meta, layers, lambda *_: None)
        with store.tx() as tx:
            for key in TILES:
                tx.put_bytes(land_place.DRAWN, land_place.tile_name(key), land_drawn.pack(Land().tile(key)), "land_drawn")
            laid = mini("space:a", self.MINI, changed)
            tx.put_bytes(land_drawn.MINI, "space:a", land_drawn.pack(laid.drawn), "land_drawn.mini")
            tx.put(land_drawn.MINI_BOX, "space:a", {"corner": list(laid.corner), "size": [30, 20]}, "land_drawn.mini")
            tx.put_bytes("land_inputs.tile", "0_0", zlib.compress(np.full((40, 40), 7, np.uint8).tobytes() + np.where(roads.any(-1), 0, 255).astype(np.uint8).tobytes()), "land_inputs")
            tx.put_bytes("paint.world.tile", "0_320_0_320", paint_tiles.tile_bytes(self.points[..., :4], self.points[..., 4:]), "paint.world")
        rank = np.ones((8, wide), np.uint8)
        patch = secret_walks.Patch(PAIR, (60, 68, 70, 70 + wide), np.full((8, wide, 8), 33, np.uint8), rank)
        secret_walks.put(store, {PAIR: secret_walks.pack(patch, [("9", "north", True)])}, "paint.world")
        self.layout = {"frames": {"spaces": {"space:a": {"front_fit": {"at": [laid.rect[0] + laid.rect[2] / 2, laid.rect[1] + laid.rect[3] / 2], "size": list(laid.rect[2:])}}}},
                       "space_grounds": {"space:a": {"mg": "FIELD"}}}

    def made(self, store):
        said = []
        exits, minis = land_place.step(store, self.layout, said.append)
        land_place.export(store, self.tmp.name, exits, minis, said.append)
        data = b""
        for name in lpf.NAMES:
            with open(os.path.join(self.tmp.name, name), "rb") as handle:
                data += handle.read()
        return data, "\n".join(said)

    def test_a_piece_drawn_without_its_sheer_ground_is_refused_by_name(self):
        pieces = ((land_place.DRAWN, land_place.tile_name(WEST_TILE), Land().tile(WEST_TILE), "land_drawn"),
                  (land_drawn.MINI, "space:a", mini("space:a", self.MINI, Land()).drawn, "land_drawn.mini"))
        for n, (kind, name, drawn, owner) in enumerate(pieces):
            with self.subTest(name):
                store = self.store("sheerless%d.sqlite" % n)
                drawn.sheer = None
                with store.tx() as tx:
                    tx.put_bytes(kind, name, land_drawn.pack(drawn), owner)
                with self.assertRaisesRegex(ValueError, "%s is drawn without its sheer ground" % name):
                    self.made(store)

    def test_an_edit_gives_the_file_of_a_cold_run_and_a_second_run_makes_nothing(self):
        store = self.store("edited.sqlite")
        first, _said = self.made(store)
        same, said = self.made(store)
        self.assertEqual(first, same)
        self.assertIn("0 of 4 tiles dirty", said)
        edits = ({"mini_tone": 40.0}, {"mini_tone": 40.0, "wide": 12}, {"mini_tone": 40.0, "wide": 12, "home": 32})
        for n, edit in enumerate(edits):
            self.fill(store, **{"mini_tone": 9.0, "wide": 9, "home": 0, **edit})
            warm, said = self.made(store)
            self.assertIn("1 of 4 tiles dirty", said)
            cold, _said = self.made(self.store("cold%d.sqlite" % n, **edit))
            self.assertEqual(warm, cold)
            self.assertNotEqual(warm, first)

    def test_the_verify_holds_the_file_to_the_pieces_and_the_paint(self):
        store = self.store("one.sqlite", home=32)
        self.made(store)
        self.assertEqual(land_place_check.faults(self.tmp.name, store)[1], {"store": [], "ways": [], "pairs": [], "lines": []})
        doc = lpf.read(self.tmp.name)
        tile = doc.tiles[WEST_TILE]
        layers = lpf.pictures(doc.codec, tile).copy()
        lpf.quadrants(layers[lpf.WAYS])[1][20, 131] ^= 64
        spoiled = lpf.tile_of(0, 0, tile.grounds, tile.spots, layers, [patch for patch in tile.patches if patch.kind == lpf.MINIATURE], doc.codec)
        lpf.write(self.tmp.name, [spoiled, *(held for key, held in doc.tiles.items() if key != WEST_TILE)], doc.words, doc.codec)
        found = land_place_check.faults(self.tmp.name, store)[1]
        self.assertTrue(found["ways"] and found["pairs"] and found["lines"], found)

    def test_the_found_lands_lines_are_judged_on_the_ground_that_is_sheer_once_found(self):
        store = self.store("found.sqlite")
        unfound, found = Land().tile(WEST_TILE), Land().tile(WEST_TILE)
        unfound.sheer, found.sheer = np.full_like(unfound.sheer, 200), np.zeros_like(found.sheer)
        with store.tx() as tx:
            for name, drawn in ((land_place.tile_name(WEST_TILE), unfound), (land_found.name_of(WEST_TILE), found)):
                tx.put_bytes(land_place.DRAWN, name, land_drawn.pack(drawn), "land_drawn")
        self.made(store)
        with mock.patch.object(land_place_check, "line_of", wraps=land_place_check.line_of) as asked:
            self.assertEqual(land_place_check.faults(self.tmp.name, store)[1]["store"], [])
        self.assertEqual(next(iter(lpf.read(self.tmp.name).tiles)), WEST_TILE)
        bare, laid, unlit = (call.args[4].any() for call in asked.call_args_list[:12:4])
        self.assertEqual((bare, laid, unlit), (True, False, True))


if __name__ == "__main__":
    unittest.main()
