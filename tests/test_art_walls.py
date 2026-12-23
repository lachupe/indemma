# tier: fast
"""A wall a room's words fill with art (FIX.1231) is laid solid on that room's side, its windows kept outside, and the release says so."""
import json
import os
import tempfile
import unittest
from typing import ClassVar
from unittest import mock

import numpy as np

from bake.edges import kit_face
from bake.room_rules import wall_kits
from bake.shared import glb, keyed_table
from bake.shared.paths import ROOT
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_pieces_file
from bake.verification import checks, world_rules
from tests.test_edges_doors import PAIR, way, world
from tests.test_side_kits import KIT_TABLE, ground_of, house_map, laid

SIDE = "h:north|"
PLAIN, WINDOWED = (wall_kits.kit_file(KIT_TABLE["elven_house"]["files"][piece]) for piece in ("wall", "wall_detail"))


def walls():
    with open(os.path.join(ROOT, keyed_table.WALL_ART), encoding="utf-8") as handle:
        return json.load(handle)["walls"]


class TheData(unittest.TestCase):
    def test_art_that_fills_a_wall_names_the_walls_it_fills(self):
        solid = wall_kits.part("solid_for_art")
        self.assertTrue(solid)
        for key, row in walls().items():
            for art in row.get("pieces", []):
                if art["cover"] in solid and art["medium"] != "framed_painting":
                    self.assertNotIn("any", art["sides"], key)

    def test_a_window_is_no_wider_than_the_table_says_and_the_wall_beside_it_is_whole(self):
        for file, half in wall_kits.windows().items():
            across = opening(os.path.join(ROOT, "assets", wall_kits.kit_file(file) + ".glb"))
            self.assertGreater(half, 0.0, file)
            self.assertLessEqual(max(abs(x) for x in across), half, file)


def opening(path):
    points = glb_triangles(path)
    reach = round(float(points[:, :, 0].max()) - 0.1, 2)
    heights, places = np.linspace(1.2, 3.0, 7), np.linspace(-reach, reach, round(reach * 40) + 1)
    front = np.array([[surface(points, x, y) for x in places] for y in heights])
    wall = np.nanmedian(front)
    open_at = np.isnan(front) | (front > wall + 0.08)
    return places[open_at.any(axis=0)]


def surface(points, x, y):
    a, b, c = points[:, 0], points[:, 1], points[:, 2]
    d = (b[:, 1] - c[:, 1]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (a[:, 1] - c[:, 1])
    with np.errstate(all="ignore"):
        u = ((b[:, 1] - c[:, 1]) * (x - c[:, 0]) + (c[:, 0] - b[:, 0]) * (y - c[:, 1])) / d
        v = ((c[:, 1] - a[:, 1]) * (x - c[:, 0]) + (a[:, 0] - c[:, 0]) * (y - c[:, 1])) / d
        hit = (u >= 0) & (v >= 0) & (u + v <= 1)
        depth = (u * a[:, 2] + v * b[:, 2] + (1 - u - v) * c[:, 2])[hit]
    return depth.min() if len(depth) else np.nan


def glb_triangles(path):
    with open(path, "rb") as handle:
        size = os.path.getsize(path)
        doc = glb.container_json(handle, size)
        handle.seek(0)
        data = handle.read()
    start = 20 + int.from_bytes(data[12:16], "little") + 8

    def values(index):
        row = doc["accessors"][index]
        view = doc["bufferViews"][row["bufferView"]]
        kind = np.dtype({5126: "<f4", 5125: "<u4", 5123: "<u2"}[row["componentType"]])
        count = {"SCALAR": 1, "VEC3": 3}[row["type"]]
        step = view.get("byteStride", kind.itemsize * count)
        begin = start + view.get("byteOffset", 0) + row.get("byteOffset", 0)
        return np.ndarray((row["count"], count), kind, data, begin, (step, kind.itemsize)).copy()

    return np.concatenate([values(part["attributes"]["POSITION"])[values(part["indices"]).ravel()].reshape(-1, 3, 3) for part in doc["meshes"][0]["primitives"]])


class TheEdge(unittest.TestCase):
    KIT: ClassVar = {"cause": "building", "family": "worked", "hewn": False, "plain": False, "built": True, "kit": "elven_house", "roofed": True, "look": "",
                     "tint": [1.0, 1.0, 1.0], "palette": "", "saturation": -1.0}

    def face(self, art, kit="elven_house"):
        with tempfile.TemporaryDirectory() as folder:
            os.makedirs(os.path.join(folder, "data", "props"))
            with open(os.path.join(folder, keyed_table.WALL_ART), "w", encoding="utf-8") as handle:
                json.dump({"walls": {"mm:1": {"pieces": [art]}}}, handle)
            step = world({"1": {"east": way(["2"])}, "2": {"west": way(["1"])}}, PAIR)
            step.project = folder
            record = {"key": "1:east|2:west", "a": "1", "dir_a": "east", "b": "2", "dir_b": "west", "kind": "closed"}
            with mock.patch.object(kit_face, "stated", side_effect=lambda *_: dict(self.KIT, kit=kit)):
                kit_face.annotate(step, record)
        return bool(record["kit_a"].get("art")), bool(record["kit_b"].get("art"))

    def test_only_the_face_whose_words_fill_that_wall_with_a_picture_is_marked(self):
        art = {"medium": "fresco", "cover": "whole_wall", "picture": "p", "sides": ["all"]}
        self.assertEqual(self.face(art), (True, False))
        self.assertEqual(self.face(dict(art, sides=["east"])), (True, False))
        for other in ({"sides": ["north"]}, {"cover": "small"}, {"cover": "band"}, {"picture": ""}, {"medium": "framed_painting"}):
            self.assertEqual(self.face(dict(art, **other)), (False, False), other)

    def test_a_kit_with_no_window_is_not_marked(self):
        self.assertEqual(self.face({"medium": "fresco", "cover": "whole_wall", "picture": "p", "sides": ["all"]}, kit="dwarven"), (False, False))


class TheWall(unittest.TestCase):
    def setUp(self):
        sk.use({"edges": [], "kit_table": dict(KIT_TABLE, elven_house=dict(KIT_TABLE["elven_house"], front=["wall_detail"]))})
        self.addCleanup(sk.use, {"edges": []})

    def built(self, art):
        rooms, edges = house_map("elven_house")
        for edge in edges:
            if edge["key"] == SIDE and art:
                edge["kit_a"] = dict(edge["kit_a"], art=True)
        _, result = laid(rooms, edges, ground_of(lambda X, Y: np.full(X.shape, 10.0)))
        return edges, result["pieces"]

    def files(self, pieces, key, role):
        return {p.mesh[4:].partition(":")[0] for p in pieces[key] if p.role == role}

    def test_the_wall_is_solid_inside_and_keeps_its_windows_outside(self):
        _, pieces = self.built(False)
        self.assertEqual((self.files(pieces, SIDE, sk.KIT), self.files(pieces, SIDE, sk.LINING)), ({WINDOWED}, {WINDOWED}))
        _, pieces = self.built(True)
        self.assertEqual((self.files(pieces, SIDE, sk.KIT), self.files(pieces, SIDE, sk.LINING)), ({PLAIN}, {WINDOWED}))
        self.assertEqual(self.files(pieces, "h:east|", sk.KIT), {WINDOWED})

    def test_the_release_names_a_window_left_in_a_wall_filled_with_art(self):
        windows = {wall_kits.kit_file(file) for file in wall_kits.windows()}
        for edges, header, rows, wanted in self.releases():
            self.assertEqual(world_rules.art_window_faults(edges, header, rows, windows), wanted)

    def test_the_verify_reads_the_shipped_file_and_fails_on_such_a_window(self):
        for edges, header, rows, wanted in self.releases():
            asked = []
            with tempfile.TemporaryDirectory() as folder:
                with open(os.path.join(folder, "side_pieces.bin"), "wb") as handle:
                    handle.write(b"-")
                shipped = checks._World(folder)
                with mock.patch.object(shipped, "edges", return_value={"edges": edges}), \
                        mock.patch.object(side_pieces_file, "of_bytes", return_value=(header, rows)):
                    checks.verify_art_walls(shipped, lambda ok, _told, name, count, asked=asked: asked.append((bool(ok), name, count)))
            self.assertEqual(asked, [(not wanted, "art_walls", len(wanted))])

    def releases(self):
        for art, wanted in ((True, []), (False, ["h:north: a window in a wall filled with art"])):
            edges, pieces = self.built(art)
            for edge in edges:
                if edge["key"] == SIDE:
                    edge["kit_a"] = dict(edge["kit_a"], art=True)
            laid_here = pieces[SIDE]
            meshes = sorted({p.mesh for p in laid_here})
            rows = np.zeros(len(laid_here), side_pieces_file.RECORD)
            rows["mesh"] = [meshes.index(p.mesh) for p in laid_here]
            rows["yaw"] = [round(p.yaw % (2 * np.pi) / (2 * np.pi) * 65535) for p in laid_here]
            yield edges, {"meshes": meshes, "edges": [SIDE]}, rows, wanted


if __name__ == "__main__":
    unittest.main()
